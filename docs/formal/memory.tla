------------------------------ MODULE memory ------------------------------
(***************************************************************************)
(* Модель памяти Saltic, черновик 0 (06.12.2026), по docs/language/        *)
(* MEMORY-MODEL.md: хранилище долгого, счётчик рёбер, этажи и их метки,    *)
(* список брошенного, закон одного хозяина, запрет кругов.                 *)
(*                                                                         *)
(* Что опущено нарочно (следующие черновики): регионы навыков и переезд    *)
(* из региона (здесь вещь рождается сразу в хранилище, как bytes),         *)
(* значение out наверх, «отпущенный» (STORE_RELEASED), насыщение метки и   *)
(* EdgesOverflow. Счётчик рёбер здесь не хранится, а считается по          *)
(* проводам (Rc) — модель проверяет закон, а не арифметику рантайма.       *)
(***************************************************************************)
EXTENDS Naturals, FiniteSets

CONSTANTS Obj,       \* вещи (платы)
          Boxes,     \* какие из них Box — у них один хозяин
          MaxFloor   \* самый глубокий этаж

ASSUME Boxes \subseteq Obj /\ MaxFloor \in Nat

VARIABLES floor,     \* текущий этаж (0 — program)
          state,     \* "none" — ещё не родилась, "store" — в хранилище, "free" — освобождена
          kids,      \* провода хранилище → хранилище
          mark,      \* метка: самый верхний этаж, который вещь видел
          roots,     \* руки навыков: что держит каждый живой этаж
          dropped,   \* список брошенного
          leaving    \* идёт выход этажа

vars == <<floor, state, kids, mark, roots, dropped, leaving>>
Floors == 0..MaxFloor

RECURSIVE Closure(_)
Closure(S) == LET N == S \cup UNION {kids[x] : x \in S}
              IN IF N = S THEN S ELSE Closure(N)

Live == {o \in Obj : state[o] = "store"}
Rc(o) == Cardinality({p \in Live : o \in kids[p]})
\* Живые руки: на время выхода руки уходящего этажа уже пусты.
Hands == UNION {roots[f] : f \in 0..(IF leaving THEN floor - 1 ELSE floor)}
Reached == Closure(roots[floor])
Min(a, b) == IF a < b THEN a ELSE b

Init == /\ floor = 0
        /\ state = [o \in Obj |-> "none"]
        /\ kids = [o \in Obj |-> {}]
        /\ mark = [o \in Obj |-> 0]
        /\ roots = [f \in Floors |-> {}]
        /\ dropped = {}
        /\ leaving = FALSE

(* Вызов навыка: новый этаж, аргументы — то, до чего дотянулся вызывающий; *)
(* передать — значит прочесть: метка аргумента не глубже вызывающего.      *)
Enter(A) == /\ ~leaving /\ floor < MaxFloor
            /\ A \subseteq Reached
            /\ floor' = floor + 1
            /\ roots' = [roots EXCEPT ![floor + 1] = A]
            /\ mark' = [o \in Obj |-> IF o \in A THEN Min(mark[o], floor) ELSE mark[o]]
            /\ UNCHANGED <<state, kids, dropped, leaving>>

(* Рождение в хранилище: метка — текущий этаж; ничья — сразу в брошенное. *)
Born(o) == /\ ~leaving /\ state[o] = "none"
           /\ state' = [state EXCEPT ![o] = "store"]
           /\ mark' = [mark EXCEPT ![o] = floor]
           /\ roots' = [roots EXCEPT ![floor] = @ \cup {o}]
           /\ dropped' = dropped \cup {o}
           /\ UNCHANGED <<floor, kids, leaving>>

(* Чтение поля: вещь в руке, метка не глубже текущего этажа. *)
Hold(o) == /\ ~leaving /\ o \in Reached \ roots[floor]
           /\ roots' = [roots EXCEPT ![floor] = @ \cup {o}]
           /\ mark' = [mark EXCEPT ![o] = Min(@, floor)]
           /\ UNCHANGED <<floor, state, kids, dropped, leaving>>

(* Запись в поле: провод p → o. Круг — запрещён (Кан при переезде);    *)
(* у Box уже есть хозяин — OwnerTaken: запись не происходит.          *)
Link(p, o) == /\ ~leaving /\ p # o /\ {p, o} \subseteq Reached
              /\ o \notin kids[p]
              /\ p \notin Closure({o})
              /\ (o \in Boxes => Rc(o) = 0)
              /\ kids' = [kids EXCEPT ![p] = @ \cup {o}]
              /\ UNCHANGED <<floor, state, mark, roots, dropped, leaving>>

(* Перезапись поля: провод снят; последний — вещь брошена. *)
Unlink(p, o) == /\ ~leaving /\ p \in Reached /\ o \in kids[p]
                /\ kids' = [kids EXCEPT ![p] = @ \ {o}]
                /\ dropped' = IF Rc(o) = 1 THEN dropped \cup {o} ELSE dropped
                /\ UNCHANGED <<floor, state, mark, roots, leaving>>

BeginExit == /\ ~leaving /\ floor > 0
             /\ leaving' = TRUE
             /\ UNCHANGED <<floor, state, kids, mark, roots, dropped>>

(* Разбор выхода: брошенное с меткой не выше уходящего этажа и без     *)
(* проводов — освобождается; у детей провод снят, ноль — в тот же разбор. *)
Collectable(o) == /\ o \in dropped /\ state[o] = "store"
                  /\ mark[o] >= floor /\ Rc(o) = 0

Collect(o) == /\ leaving /\ Collectable(o)
              /\ state' = [state EXCEPT ![o] = "free"]
              /\ kids' = [kids EXCEPT ![o] = {}]
              /\ dropped' = (dropped \ {o}) \cup {c \in kids[o] : Rc(c) = 1}
              /\ UNCHANGED <<floor, mark, roots, leaving>>

FinishExit == /\ leaving /\ ~\E o \in Obj : Collectable(o)
              /\ floor' = floor - 1
              /\ roots' = [roots EXCEPT ![floor] = {}]
              /\ dropped' = {o \in dropped : state[o] = "store" /\ Rc(o) = 0}
              /\ leaving' = FALSE
              /\ UNCHANGED <<state, kids, mark>>

Next == \/ \E A \in SUBSET Obj : Enter(A)
        \/ \E o \in Obj : Born(o) \/ Hold(o) \/ Collect(o)
        \/ \E p, o \in Obj : Link(p, o) \/ Unlink(p, o)
        \/ BeginExit \/ FinishExit

Spec == Init /\ [][Next]_vars

(***************************************************************************)
(* Законы, которые TLC проверяет в каждом достижимом состоянии.          *)
(***************************************************************************)
TypeOK == /\ floor \in Floors
          /\ state \in [Obj -> {"none", "store", "free"}]
          /\ kids \in [Obj -> SUBSET Obj]
          /\ mark \in [Obj -> Floors]
          /\ dropped \subseteq Obj
          /\ leaving \in BOOLEAN

\* Нет висячих ссылок: руки и провода ведут только к живому.
NoDangling == /\ \A o \in Hands : state[o] = "store"
              /\ \A p \in Live : kids[p] \subseteq Live

\* Дисциплина меток: в руке этажа f — метка не глубже f.
MarksHold == \A f \in 0..(IF leaving THEN floor - 1 ELSE floor) : \A o \in roots[f] : mark[o] <= f

\* Мусор не теряется: без проводов и без рук — значит в списке брошенного.
NoLostGarbage == \A o \in Live : (Rc(o) = 0 /\ o \notin Hands) => o \in dropped

\* Один хозяин у Box.
OneOwner == \A b \in Boxes \cap Live : Rc(b) <= 1

\* Нет кругов в хранилище.
Acyclic == \A o \in Live : o \notin Closure(kids[o])
=============================================================================
