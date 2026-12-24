------------------------------ MODULE cycles ------------------------------
(***************************************************************************)
(* Запрет кругов порядком, черновик 0 (24.12.2026, ZEP-233). Правила —     *)
(* docs/standards/biome/0002-memory.md (SBL-0002), раздел «Циклы ссылок    *)
(* запрещены»; словарь — тот же, что в memory.tla: вещи Obj, состояние     *)
(* state (none / store / free), провода хранилище → хранилище kids         *)
(* (провод p → o: в поле p лежит o, p — хозяин).                           *)
(*                                                                         *)
(* Вместо обхода с бюджетом — ранг у каждой живой вещи и закон порядка:    *)
(* провод только от старшего к младшему, rank[p] < rank[o]. Запись провода *)
(* — динамический топологический порядок Пирса — Келли (Pearce, Kelly,     *)
(* «A Dynamic Topological Sort Algorithm for Directed Acyclic Graphs»,     *)
(* 2006):                                                                  *)
(*   - rank[p] < rank[o] — порядок уже верен, провод пишется без поиска;   *)
(*   - иначе зона — ранги lb = rank[o] … ub = rank[p]: поиск вперёд от o   *)
(*     по вещам с рангом не больше ub (deltaF); дошли до p — круг, отказ;  *)
(*     иначе поиск назад от p по хозяевам с рангом не меньше lb (deltaB);  *)
(*     ранги вещей deltaB ∪ deltaF раздаются заново из их же пула:         *)
(*     сначала deltaB, потом deltaF, внутри каждой — в прежнем порядке.    *)
(*                                                                         *)
(* Оракул — достижимость, посчитанная прямо по всему графу (Closure, как   *)
(* в memory.tla); закон NoFalseRefusal сверяет с ним каждое решение.       *)
(*                                                                         *)
(* Нарочно опущено: этажи, руки и список брошенного (их держит memory.tla; *)
(* здесь освобождение разрешено всякой вещи без входящих проводов — это    *)
(* надмножество поведений SBL-0002), закон одного хозяина (OwnerTaken      *)
(* после записи — это снятие провода, порядок от снятия не портится),      *)
(* «отпущенный» (STORE_RELEASED), перенос связки вещей rt_store_move.      *)
(* Поиск в зоне — один атомарный шаг: модель проверяет алгоритм, не        *)
(* команды рантайма.                                                       *)
(***************************************************************************)
EXTENDS Naturals, FiniteSets

CONSTANTS Obj,       \* вещи (платы); ячейка освобождённой может родиться снова
          MaxRank    \* ранги — 1..MaxRank (не меньше числа вещей)

ASSUME MaxRank \in Nat /\ MaxRank >= Cardinality(Obj)

VARIABLES state,     \* "none" — ещё не родилась, "store" — в хранилище, "free" — освобождена
          kids,      \* провода хранилище → хранилище
          rank,      \* ранг живой вещи (0 — у неживой)
          last       \* итог последней записи провода — для законов

vars == <<state, kids, rank, last>>
Ranks == 1..MaxRank
NoWrite == [kind |-> "other", p |-> CHOOSE o \in Obj : TRUE, o |-> CHOOSE o \in Obj : TRUE,
            cycle |-> FALSE, refused |-> FALSE, fast |-> FALSE]

Live == {o \in Obj : state[o] = "store"}

\* Оракул: всё, что достижимо из S по проводам (S включительно).
RECURSIVE Closure(_)
Closure(S) == LET N == S \cup UNION {kids[x] : x \in S}
              IN IF N = S THEN S ELSE Closure(N)
WouldCycle(p, o) == p \in Closure({o})          \* провод p → o замкнул бы круг (p = o — тоже)

\* Пирс — Келли: поиск вперёд не выходит выше ub, назад — ниже lb.
RECURSIVE Forward(_, _)
Forward(S, ub) == LET N == S \cup {w \in UNION {kids[v] : v \in S} : rank[w] <= ub}
                  IN IF N = S THEN S ELSE Forward(N, ub)
Owners(S) == {v \in Live : kids[v] \cap S # {}}
RECURSIVE Backward(_, _)
Backward(S, lb) == LET N == S \cup {v \in Owners(S) : rank[v] >= lb}
                   IN IF N = S THEN S ELSE Backward(N, lb)

\* k-й по величине ранг пула (k от 1).
Kth(Pool, k) == CHOOSE r \in Pool : Cardinality({q \in Pool : q <= r}) = k

\* Новые ранги зоны: deltaB, затем deltaF, каждая — в прежнем порядке.
Reorder(dB, dF) ==
    LET Pool == {rank[w] : w \in dB \cup dF}
        Pos(w) == IF w \in dB
                  THEN Cardinality({v \in dB : rank[v] <= rank[w]})
                  ELSE Cardinality(dB) + Cardinality({v \in dF : rank[v] <= rank[w]})
    IN [w \in Obj |-> IF w \in dB \cup dF THEN Kth(Pool, Pos(w)) ELSE rank[w]]

Init == /\ state = [o \in Obj |-> "none"]
        /\ kids = [o \in Obj |-> {}]
        /\ rank = [o \in Obj |-> 0]
        /\ last = NoWrite

(* Рождение в хранилище: свободный ранг — любой (политику выдачи рантайм *)
(* выберет сам; модель проверяет все). Проводов у новорождённой нет.     *)
Born(o, r) == /\ state[o] \in {"none", "free"}
              /\ r \notin {rank[w] : w \in Live}
              /\ state' = [state EXCEPT ![o] = "store"]
              /\ rank' = [rank EXCEPT ![o] = r]
              /\ last' = NoWrite
              /\ UNCHANGED kids

(* Запись в поле: провод p → o. *)
Link(p, o) ==
    /\ {p, o} \subseteq Live /\ o \notin kids[p]
    /\ LET lb == rank[o]
           ub == rank[p]
           fast == lb > ub
           dF == Forward({o}, ub)
           refused == ~fast /\ p \in dF
           dB == Backward({p}, lb)
       IN /\ last' = [kind |-> "write", p |-> p, o |-> o, cycle |-> WouldCycle(p, o),
                      refused |-> refused, fast |-> fast]
          /\ IF refused
             THEN UNCHANGED <<kids, rank>>                \* CycleForbidden: поле не записано
             ELSE /\ kids' = [kids EXCEPT ![p] = @ \cup {o}]
                  /\ rank' = IF fast THEN rank ELSE Reorder(dB, dF)
    /\ UNCHANGED state

(* Перезапись поля или откат OwnerTaken: провод снят, ранги не трогаются. *)
Unlink(p, o) == /\ p \in Live /\ o \in kids[p]
                /\ kids' = [kids EXCEPT ![p] = @ \ {o}]
                /\ last' = NoWrite
                /\ UNCHANGED <<state, rank>>

(* Освобождение (разбор брошенного, SBL-0002): входящих проводов нет;  *)
(* свои провода вещь снимает. Ранг уходит вместе с ней — дыра в рангах *)
(* живых порядок не портит, перенумерация не нужна.                  *)
Collect(o) == /\ o \in Live /\ Owners({o}) = {}
              /\ state' = [state EXCEPT ![o] = "free"]
              /\ kids' = [kids EXCEPT ![o] = {}]
              /\ rank' = [rank EXCEPT ![o] = 0]
              /\ last' = NoWrite

Next == \/ \E o \in Obj, r \in Ranks : Born(o, r)
        \/ \E o \in Obj : Collect(o)
        \/ \E p, o \in Obj : Link(p, o) \/ Unlink(p, o)

Spec == Init /\ [][Next]_vars

(***************************************************************************)
(* Законы, которые TLC проверяет в каждом достижимом состоянии.          *)
(***************************************************************************)
TypeOK == /\ state \in [Obj -> {"none", "store", "free"}]
          /\ kids \in [Obj -> SUBSET Obj]
          /\ rank \in [Obj -> 0..MaxRank]
          /\ \A o \in Obj : (rank[o] # 0) <=> (o \in Live)

\* Провода — только между живыми (у неживой проводов нет).
NoDangling == \A p \in Obj : kids[p] # {} => p \in Live /\ kids[p] \subseteq Live

\* Нет кругов в хранилище (тот же закон, что в memory.tla).
Acyclic == \A o \in Live : o \notin Closure(kids[o])

\* Порядок: провод от старшего к младшему.
OrderRespected == \A p \in Live : \A o \in kids[p] : rank[p] < rank[o]

\* Ранги живых различны.
RanksDistinct == \A a, b \in Live : a # b => rank[a] # rank[b]

\* Отказ ровно тогда, когда провод замкнул бы круг (по оракулу).
NoFalseRefusal == last.kind = "write" => (last.refused <=> last.cycle)

\* Быстрый путь (порядок уже верен) не пропускает круг.
FastPathSound == last.fast => ~last.cycle

(* Закон шага: запись меняет ранги только внутри зоны [rank o, rank p], *)
(* и новые ранги — из той же зоны; всякий другой шаг рангов живых не    *)
(* меняет. Это и есть граница работы: чужие вещи не трогаются.          *)
ZoneOnly ==
    [][\A w \in Obj :
         (state[w] = "store" /\ state'[w] = "store" /\ rank'[w] # rank[w]) =>
             /\ last'.kind = "write"
             /\ rank[last'.o] <= rank[w] /\ rank[w] <= rank[last'.p]
             /\ rank[last'.o] <= rank'[w] /\ rank'[w] <= rank[last'.p]]_vars
=============================================================================
