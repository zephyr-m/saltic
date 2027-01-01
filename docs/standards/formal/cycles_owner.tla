---------------------------- MODULE cycles_owner ----------------------------
(***************************************************************************)
(* Запрет кругов подъёмом по хозяину: способ (е) сравнения ZEP-233         *)
(* (02.01.2027). Рангов нет. У Box хозяин один (SBL-0002, «Один хозяин»),  *)
(* поэтому круг p → o → … → p виден снизу: от p вверх по хозяевам до корня.*)
(* Вернулись в p — круг. У группы хозяев бывает больше одного (развилка) — *)
(* тогда обход вниз от o без бюджета.                                      *)
(*                                                                         *)
(* kids — слова полей; released — брошенный отпустил своё: слова полей на  *)
(* месте, рёбра сняты. Ребро p → o есть, когда o \in kids[p] и p не        *)
(* отпущен. Запись: p и o берут своё обратно (rt_store_unrelease,          *)
(* rt_store_take), потом проверка; отказ — откат.                          *)
(*                                                                         *)
(* Way: "after" — подъём после взятия рёбер; "before" — до взятия;         *)
(*      "now" — как в рантайме сегодня: у p нет рёбер — проверки нет.      *)
(*      "open" — after, но закон одного хозяина не держится (OwnerTaken не  *)
(*      падает): второй хозяин у Box возможен.                             *)
(***************************************************************************)
EXTENDS Integers, FiniteSets
CONSTANTS Obj, Box, Way
VARIABLES live, kids, released, last
vars == <<live, kids, released, last>>
None == [kind |-> "other", cycle |-> FALSE, refused |-> FALSE, fork |-> FALSE]

RECURSIVE Closure(_, _)
Closure(S, K) == LET N == S \cup UNION {K[x] : x \in S} IN IF N = S THEN S ELSE Closure(N, K)
Owners(x, K, R) == {v \in live : v \notin R /\ x \in K[v]}
\* Отпустить: вещь без рёбер отпускает своё, и так вглубь.
RECURSIVE Settle(_, _, _)
Settle(C, K, R) == LET N == {x \in C : x \notin R /\ Owners(x, K, R) = {}}
                   IN IF N = {} THEN R
                      ELSE Settle(C \cup UNION {K[x] : x \in N}, K, R \cup N)
\* Взять обратно: отпущенный возвращает рёбра детям, и так вглубь.
Retaken(S, K, R) == R \ Closure(S \cap R, [x \in Obj |-> IF x \in R THEN K[x] ELSE {}])

\* Подъём от x: "root" — дошли до корня, "ring" — вернулись в p, "fork" — хозяев больше одного.
RECURSIVE Climb(_, _, _, _, _)
Climb(x, p, K, R, n) ==
    LET O == Owners(x, K, R)
    IN IF O = {} THEN "root"
       ELSE IF Cardinality(O) > 1 THEN "fork"
       ELSE LET v == CHOOSE v \in O : TRUE
            IN IF v = p THEN "ring" ELSE IF n = 0 THEN "lost" ELSE Climb(v, p, K, R, n - 1)
TwoOwners(K, R) == \E b \in Box \cap live : Cardinality(Owners(b, K, R)) > 1

Init == live = {} /\ kids = [o \in Obj |-> {}] /\ released = {} /\ last = None
\* Box рождается пустым, группа — сразу с детьми и больше не меняется.
Born(o, S) == /\ o \notin live /\ S \subseteq live /\ (o \in Box => S = {})
              /\ LET K == [kids EXCEPT ![o] = S]
                     R == Retaken(S, K, released)
                     L == live \cup {o}
                 IN /\ Way = "open" \/ \A b \in Box \cap L : Cardinality({v \in L : v \notin R /\ b \in K[v]}) <= 1
                    /\ live' = L /\ kids' = K /\ released' = R
              /\ last' = None
Link(p, o) ==
    /\ {p, o} \subseteq live /\ p \in Box /\ o \notin kids[p]
    /\ LET K == [kids EXCEPT ![p] = @ \cup {o}]
           R0 == Retaken({p}, kids, released)
           R == Retaken({p, o}, K, released)
           low == p \in Closure({o}, kids)
           seen == CASE Way \in {"after", "open"} -> IF p = o THEN "ring" ELSE Climb(p, p, K, R, Cardinality(Obj))
                     [] Way = "before" -> IF o \in {p} THEN "ring"
                                          ELSE Climb(p, o, kids, R0, Cardinality(Obj))
                     [] Way = "now" -> IF p = o THEN "ring"
                                       ELSE IF Owners(p, kids, R0) = {} THEN "root" ELSE "fork"
           ring == seen = "ring" \/ (seen = "fork" /\ low)
           twice == Way # "open" /\ TwoOwners(K, R)
       IN /\ last' = [kind |-> "write", cycle |-> low, refused |-> ring, fork |-> seen = "fork",
                      twice |-> twice, lost |-> seen = "lost"]
          /\ IF ring \/ twice
             THEN UNCHANGED <<kids, released>>          \* откат целиком
             ELSE kids' = K /\ released' = R
    /\ UNCHANGED live
Unlink(p, o) == /\ p \in live \cap Box /\ o \in kids[p]
                /\ LET K == [kids EXCEPT ![p] = @ \ {o}]
                       R0 == Retaken({p}, kids, released)
                   IN (Way = "open" \/ ~TwoOwners(kids, R0)) /\ kids' = K /\ released' = Settle({o}, K, R0)
                /\ last' = None /\ UNCHANGED live
\* Метка этажа держит детей не меньше отпущенного: умирает вещь, на которую не смотрит ни одно поле.
Collect(o) == /\ o \in live /\ \A v \in live : o \notin kids[v]
              /\ LET K == [kids EXCEPT ![o] = {}]
                 IN kids' = K /\ released' = Settle(kids[o], K, released \ {o}) \ {o}
              /\ live' = live \ {o} /\ last' = None

Next == \/ \E o \in Obj, S \in SUBSET Obj : Born(o, S)
        \/ \E o \in Obj : Collect(o)
        \/ \E p, o \in Obj : Link(p, o) \/ Unlink(p, o)
Spec == Init /\ [][Next]_vars

NoDangling == \A p \in Obj : kids[p] # {} => p \in live /\ kids[p] \subseteq live
\* Кругов нет по словам полей — значит, и отпущенный не вернёт круг потом.
Acyclic == \A o \in live : o \notin Closure(kids[o], kids)
OneOwner == ~TwoOwners(kids, released)
\* Отказ ровно тогда, когда круг; при двух хозяевах запись и так отклонена (OwnerTaken).
NoFalseRefusal == last.kind = "write" => \/ last.refused <=> last.cycle
                                         \/ last.twice
NeverLost == last.kind = "write" => ~last.lost \/ last.twice
=============================================================================
