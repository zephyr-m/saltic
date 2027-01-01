---------------------------- MODULE cycles_ways ----------------------------
(***************************************************************************)
(* Запрет кругов порядком: остальные способы сравнения ZEP-233 (02.01.2027) *)
(* на том же словаре и с тем же оракулом, что cycles.tla (а, Пирс — Келли). *)
(* Way — способ:                                                           *)
(*   "mnr"    — (б) Marchetti-Spaccamela, Nanni, Rohnert: только поиск     *)
(*              вперёд, найденное встаёт за p, вся остальная зона — ниже;  *)
(*   "bfgt"   — (в) Bender, Fineman, Gilbert, Tarjan: уровни, поиск назад  *)
(*              внутри уровня с бюджетом (здесь обрыв — любой), подъём;    *)
(*   "hybrid" — (г) Пирс — Келли, но у вещи с числом хозяев больше Few     *)
(*              списка нет: поиск назад на ней обрывается, дальше — mnr;   *)
(*   "naive"  — (г) в лоб: после обрыва — подъём, как у gap;               *)
(*   "gap"    — (д) ранги с пропусками, без различия: поиск вперёд, подъём *)
(*              найденного выше p каскадом; ранги кончились — все заново   *)
(*              по глубине; p без хозяев — опускается без поиска.          *)
(* Хозяева считаются по полям (kids), не по счётчику рёбер.                *)
(***************************************************************************)
EXTENDS Integers, FiniteSets
CONSTANTS Obj, MaxRank, Way, Few
VARIABLES live, kids, rank, last
vars == <<live, kids, rank, last>>
Distinct == Way \in {"mnr", "hybrid"}
None == [kind |-> "other", cycle |-> FALSE, refused |-> FALSE, fast |-> FALSE, same |-> TRUE]

RECURSIVE Closure(_, _)
Closure(S, K) == LET N == S \cup UNION {K[x] : x \in S} IN IF N = S THEN S ELSE Closure(N, K)
RECURSIVE Forward(_, _)
Forward(S, ub) == LET N == S \cup {w \in UNION {kids[v] : v \in S} : rank[w] <= ub}
                  IN IF N = S THEN S ELSE Forward(N, ub)
Owners(x) == {v \in live : x \in kids[v]}
RECURSIVE Backward(_, _)
Backward(S, lb) == LET N == S \cup {v \in UNION {Owners(x) : x \in S} : rank[v] >= lb}
                   IN IF N = S THEN S ELSE Backward(N, lb)
RECURSIVE SameLevel(_)
SameLevel(S) == LET N == S \cup {v \in live : \E x \in S : x \in kids[v] /\ rank[v] = rank[x]}
                IN IF N = S THEN S ELSE SameLevel(N)

Kth(Pool, k) == CHOOSE r \in Pool : Cardinality({q \in Pool : q <= r}) = k
Reorder(dB, dF) ==
    LET Pool == {rank[w] : w \in dB \cup dF}
        Pos(w) == IF w \in dB THEN Cardinality({v \in dB : rank[v] <= rank[w]})
                  ELSE Cardinality(dB) + Cardinality({v \in dF : rank[v] <= rank[w]})
    IN [w \in Obj |-> IF w \in dB \cup dF THEN Kth(Pool, Pos(w)) ELSE rank[w]]
Zone(lb, ub) == {w \in live : lb <= rank[w] /\ rank[w] <= ub}

\* Глубина — самый длинный путь от корня: верный порядок для любого графа без кругов.
RECURSIVE Depth(_, _)
Depth(x, K) == LET O == {v \in live : x \in K[v]}
               IN IF O = {} THEN 1 ELSE 1 + CHOOSE d \in {Depth(v, K) : v \in O} :
                                                 \A v \in O : Depth(v, K) <= d
\* Подъём каскадом: пока есть провод не по порядку — ребёнок выше хозяина (step — насколько).
RECURSIVE Raise(_, _, _)
Raise(R, K, step) ==
    LET Bad == {e \in live \X live : e[2] \in K[e[1]] /\ R[e[2]] < R[e[1]] + step}
    IN IF Bad = {} THEN R
       ELSE LET e == CHOOSE e \in Bad : TRUE IN Raise([R EXCEPT ![e[2]] = R[e[1]] + step], K, step)
Fit(R, K) == IF \A x \in live : R[x] <= MaxRank THEN R
             ELSE [x \in Obj |-> IF x \in live THEN Depth(x, K) ELSE 0]

Init == live = {} /\ kids = [o \in Obj |-> {}] /\ rank = [o \in Obj |-> 0] /\ last = None
Born(o, r) == /\ o \notin live
              /\ Distinct => r \notin {rank[w] : w \in live}
              /\ live' = live \cup {o} /\ rank' = [rank EXCEPT ![o] = r]
              /\ last' = None /\ UNCHANGED kids
Unlink(p, o) == /\ o \in kids[p] /\ kids' = [kids EXCEPT ![p] = @ \ {o}]
                /\ last' = None /\ UNCHANGED <<live, rank>>
Collect(o) == /\ o \in live /\ Owners(o) = {}
              /\ live' = live \ {o} /\ kids' = [kids EXCEPT ![o] = {}]
              /\ rank' = [rank EXCEPT ![o] = 0] /\ last' = None

Answer(p, o, fast, refused, R) ==
    /\ kids' = IF refused THEN kids ELSE [kids EXCEPT ![p] = @ \cup {o}]
    /\ rank' = IF refused THEN rank ELSE R
    /\ last' = [kind |-> "write", cycle |-> p \in Closure({o}, kids), refused |-> refused,
                fast |-> fast, same |-> refused => rank' = rank]
    /\ UNCHANGED live

Link(p, o) ==
    LET K == [kids EXCEPT ![p] = @ \cup {o}]
        F == Forward({o}, rank[p])
        fast == rank[p] < rank[o]
        Mnr == Reorder(Zone(rank[o], rank[p]) \ F, F)
        Up == Fit(Raise(rank, K, 1), K)
        Full == Backward({p}, rank[o])
        \* поиск назад видит хозяев только у вещей, где список есть
        Torn == \E x \in Full : Cardinality(Owners(x)) > Few
    IN /\ {p, o} \subseteq live /\ o \notin kids[p]
       /\ IF fast THEN Answer(p, o, TRUE, FALSE, rank)
          ELSE CASE Way = "mnr" -> Answer(p, o, FALSE, p \in F, IF p \in F THEN rank ELSE Mnr)
                 [] Way = "hybrid" -> Answer(p, o, FALSE, p \in F,
                       IF p \in F THEN rank ELSE IF Torn THEN Mnr ELSE Reorder(Full, F))
                 [] Way = "naive" -> Answer(p, o, FALSE, p \in F,
                       IF p \in F THEN rank ELSE IF Torn THEN Up ELSE Reorder(Full, F))
                 [] Way = "gap" ->
                       IF Owners(p) = {} /\ p # o /\ rank[o] > 1
                       THEN Answer(p, o, TRUE, FALSE, [rank EXCEPT ![p] = rank[o] - 1])
                       ELSE Answer(p, o, FALSE, p \in F, IF p \in F THEN rank ELSE Up)
                 [] Way = "bfgt" ->
                       LET B == SameLevel({p}) IN
                       \/ IF o \in B THEN Answer(p, o, FALSE, TRUE, rank)
                          ELSE IF rank[o] = rank[p] THEN Answer(p, o, FALSE, FALSE, rank)
                          ELSE Answer(p, o, FALSE, p \in F,
                                      IF p \in F THEN rank ELSE Raise(rank, K, 0))
                       \/ \* бюджет кончился раньше: o — на уровень выше p
                          /\ B # {p} /\ rank[p] < MaxRank
                          /\ LET G == Forward({o}, rank[p] + 1)
                                 R0 == [rank EXCEPT ![o] = rank[p] + 1]
                             IN Answer(p, o, FALSE, p \in G, IF p \in G THEN rank ELSE Raise(R0, K, 0))

Next == \/ \E o \in Obj, r \in 1..MaxRank : Born(o, r)
        \/ \E o \in Obj : Collect(o)
        \/ \E p, o \in Obj : Link(p, o) \/ Unlink(p, o)
Spec == Init /\ [][Next]_vars

TypeOK == rank \in [Obj -> 0..MaxRank] /\ \A o \in Obj : (rank[o] # 0) <=> (o \in live)
NoDangling == \A p \in Obj : kids[p] # {} => p \in live /\ kids[p] \subseteq live
Acyclic == \A o \in live : o \notin Closure(kids[o], kids)
OrderRespected == \A p \in live : \A o \in kids[p] :
                     IF Way = "bfgt" THEN rank[p] <= rank[o] ELSE rank[p] < rank[o]
RanksDistinct == Distinct => \A a, b \in live : a # b => rank[a] # rank[b]
NoFalseRefusal == last.kind = "write" => (last.refused <=> last.cycle)
FastPathSound == last.fast => ~last.cycle
RefusalKeepsRanks == last.same
=============================================================================
