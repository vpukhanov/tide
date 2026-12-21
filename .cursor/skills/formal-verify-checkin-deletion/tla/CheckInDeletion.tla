--------------------------- MODULE CheckInDeletion ---------------------------
\* Model of one TideDay in CheckInStore under iCloud-style record sync.
\*
\* Code this spec describes (sync commit is recorded in SKILL.md):
\*   Tide/Services/CheckIns/CheckInStore.swift
\*     Records.init, save, delete, nextRevision, reload
\*   Packages/TideShared/Sources/TideShared/CheckIns/CheckInRecord.swift
\*     recordID, revision, deletionRevision
\*   Packages/TideShared/Sources/TideShared/CheckIns/DeletedCheckIn.swift
\*
\* Each device keeps CheckInRecord rows and DeletedCheckIn tombstones.
\* CloudKit may deliver those rows in any order, including copies written
\* before a deletion the receiving device has not applied yet. The journal
\* shows Records.latest for that day after reload.
\*
\* A later save that has already seen the tombstone may create a new entry.
\* That is what CheckInStoreTests.loggedAgain expects. This spec does not
\* forbid that new entry.

EXTENDS Naturals, FiniteSets, TLC

CONSTANTS Devices, MaxRev, MaxId

NoRec == [id |-> 0, rev |-> 0, delRev |-> 0, answers |-> FALSE, meds |-> FALSE]

VARIABLES
    store,          \* [Devices -> SUBSET records] local CheckInRecord rows
    tomb,           \* [Devices -> 0..MaxRev] max DeletedCheckIn.revision, 0 if none
    cloudStore,     \* records CloudKit still holds, including rows a device deleted
    cloudTomb,      \* max tombstone CloudKit holds
    rev,            \* last revision assigned by nextRevision
    nextId          \* next recordID

vars == <<store, tomb, cloudStore, cloudTomb, rev, nextId>>

\* CheckInStore.Records.init: skip deletionRevision < deletedThrough, then keep the
\* greatest (deletionRevision, revision, recordID).
Live(recs, t) == {r \in recs : r.delRev >= t}

Beats(a, b) ==
    \/ a.delRev > b.delRev
    \/ /\ a.delRev = b.delRev
       /\ a.rev > b.rev
    \/ /\ a.delRev = b.delRev
       /\ a.rev = b.rev
       /\ a.id > b.id

Winner(recs, t) ==
    LET live == Live(recs, t) IN
    IF live = {} THEN NoRec
    ELSE CHOOSE r \in live : \A s \in live : r = s \/ Beats(r, s)

Visible(d) == Winner(store[d], tomb[d])

VisibleAnswers(d) == Visible(d).answers
VisibleMeds(d) == Visible(d).meds
HasVisible(d) == Visible(d) # NoRec

\* nextRevision(after:): modeled as a global strictly increasing counter.
BumpRev == rev < MaxRev
NextRev == rev + 1

CanAlloc == nextId <= MaxId

\* Merge two copies of the same recordID: keep the higher revision.
\* Distinct IDs both remain, matching the comment that CloudKit can import
\* separate records created for the same day while offline.
SameIdKeepNewer(recs) ==
    {r \in recs :
        \A s \in recs : s.id # r.id \/ s.rev < r.rev \/ (s.rev = r.rev /\ s.delRev <= r.delRev)}

MergeStores(a, b) == SameIdKeepNewer(a \cup b)

Init ==
    /\ store = [d \in Devices |-> {}]
    /\ tomb = [d \in Devices |-> 0]
    /\ cloudStore = {}
    /\ cloudTomb = 0
    /\ rev = 0
    /\ nextId = 1

\* CheckInStore.save: update the live winner in place, or insert a row stamped
\* with the tombstone generation this device has already seen.
SaveAnswers(d) ==
    /\ BumpRev
    /\ LET w == Visible(d) IN
       \/ /\ w # NoRec
          /\ store' = [store EXCEPT ![d] =
                 (store[d] \ {w}) \cup
                 {[id |-> w.id, rev |-> NextRev, delRev |-> w.delRev,
                   answers |-> TRUE, meds |-> w.meds]}]
          /\ nextId' = nextId
       \/ /\ w = NoRec
          /\ CanAlloc
          /\ store' = [store EXCEPT ![d] =
                 store[d] \cup
                 {[id |-> nextId, rev |-> NextRev, delRev |-> tomb[d],
                   answers |-> TRUE, meds |-> FALSE]}]
          /\ nextId' = nextId + 1
    /\ rev' = NextRev
    /\ UNCHANGED <<tomb, cloudStore, cloudTomb>>

SaveMeds(d) ==
    /\ BumpRev
    /\ LET w == Visible(d) IN
       \/ /\ w # NoRec
          /\ store' = [store EXCEPT ![d] =
                 (store[d] \ {w}) \cup
                 {[id |-> w.id, rev |-> NextRev, delRev |-> w.delRev,
                   answers |-> w.answers, meds |-> TRUE]}]
          /\ nextId' = nextId
       \/ /\ w = NoRec
          /\ CanAlloc
          /\ store' = [store EXCEPT ![d] =
                 store[d] \cup
                 {[id |-> nextId, rev |-> NextRev, delRev |-> tomb[d],
                   answers |-> FALSE, meds |-> TRUE]}]
          /\ nextId' = nextId + 1
    /\ rev' = NextRev
    /\ UNCHANGED <<tomb, cloudStore, cloudTomb>>

\* CheckInStore.delete(..., contents: .checkIn)
\* Removes every local row for the day, writes a tombstone, and keeps a
\* medication snapshot in the new deletion generation when one remains.
DeleteCheckIn(d) ==
    /\ BumpRev
    /\ HasVisible(d)
    /\ VisibleAnswers(d)
    /\ LET w == Visible(d) IN
       /\ tomb' = [tomb EXCEPT ![d] = NextRev]
       /\ \/ /\ w.meds
             /\ CanAlloc
             /\ store' = [store EXCEPT ![d] =
                    {[id |-> nextId, rev |-> NextRev, delRev |-> NextRev,
                      answers |-> FALSE, meds |-> TRUE]}]
             /\ nextId' = nextId + 1
          \/ /\ ~w.meds
             /\ store' = [store EXCEPT ![d] = {}]
             /\ nextId' = nextId
    /\ rev' = NextRev
    /\ UNCHANGED <<cloudStore, cloudTomb>>

\* CheckInStore.delete(..., contents: .medications)
DeleteMeds(d) ==
    /\ BumpRev
    /\ HasVisible(d)
    /\ VisibleMeds(d)
    /\ LET w == Visible(d) IN
       /\ tomb' = [tomb EXCEPT ![d] = NextRev]
       /\ \/ /\ w.answers
             /\ CanAlloc
             /\ store' = [store EXCEPT ![d] =
                    {[id |-> nextId, rev |-> NextRev, delRev |-> NextRev,
                      answers |-> TRUE, meds |-> FALSE]}]
             /\ nextId' = nextId + 1
          \/ /\ ~w.answers
             /\ store' = [store EXCEPT ![d] = {}]
             /\ nextId' = nextId
    /\ rev' = NextRev
    /\ UNCHANGED <<cloudStore, cloudTomb>>

\* Device publishes rows or the tombstone. CloudKit may deliver those two
\* kinds of write in either order. This model never drops cloud rows, which
\* is the offline-copy case the store comments describe.
PushRecords(d) ==
    /\ cloudStore' = MergeStores(cloudStore, store[d])
    /\ UNCHANGED <<store, tomb, cloudTomb, rev, nextId>>

PushTomb(d) ==
    /\ tomb[d] > cloudTomb
    /\ cloudTomb' = tomb[d]
    /\ UNCHANGED <<store, tomb, cloudStore, rev, nextId>>

\* Device imports cloud rows or the tombstone, then CheckInStore.reload.
\* Records can arrive before the matching DeletedCheckIn.
PullRecords(d) ==
    /\ store' = [store EXCEPT ![d] = MergeStores(store[d], cloudStore)]
    /\ UNCHANGED <<tomb, cloudStore, cloudTomb, rev, nextId>>

PullTomb(d) ==
    /\ cloudTomb > tomb[d]
    /\ tomb' = [tomb EXCEPT ![d] = cloudTomb]
    /\ UNCHANGED <<store, cloudStore, cloudTomb, rev, nextId>>

Next ==
    \/ \E d \in Devices :
        \/ SaveAnswers(d)
        \/ SaveMeds(d)
        \/ DeleteCheckIn(d)
        \/ DeleteMeds(d)
        \/ PushRecords(d)
        \/ PushTomb(d)
        \/ PullRecords(d)
        \/ PullTomb(d)

Spec == Init /\ [][Next]_vars

-----------------------------------------------------------------------------
\* A visible row is never from a generation older than a tombstone this device
\* has already stored. Harm if broken: a deleted check-in or medication change
\* reappears after iCloud delivers an older copy.
VisibleIsCurrentGeneration ==
    \A d \in Devices :
        Visible(d) = NoRec \/ Visible(d).delRev >= tomb[d]

\* The journal never shows answers or medications from a skipped older row.
\* After delete(.checkIn), a retained medication row has empty answers.
\* After delete(.medications), a retained answers row has no medication list.
VisibleComesFromALiveRow ==
    \A d \in Devices :
        Visible(d) = NoRec \/ Visible(d) \in Live(store[d], tomb[d])

\* Devices that currently hold the same rows and tombstone show the same entry.
\* Harm if broken: two phones disagree about whether a day was deleted.
SameStoreSameView ==
    \A d1, d2 \in Devices :
        (store[d1] = store[d2] /\ tomb[d1] = tomb[d2]) => Visible(d1) = Visible(d2)

\* Records can arrive before the matching tombstone. Among rows this device
\* still treats as live, the later deletion generation wins even if an older
\* row has a higher revision. Harm if broken: an offline edit made before the
\* delete outranks the retained row that recorded the delete.
WinnerPrefersLaterDeletionGeneration ==
    \A d \in Devices :
        LET live == Live(store[d], tomb[d]) IN
        Visible(d) = NoRec \/ \A r \in live : r.delRev <= Visible(d).delRev

\* Inside one deletion generation, the higher revision wins. Harm if broken:
\* an older save hides a newer edit after both phones come back online.
WinnerPrefersHigherRevision ==
    \A d \in Devices :
        LET live == Live(store[d], tomb[d])
            w == Visible(d) IN
        w = NoRec \/
          \A r \in live : r.delRev < w.delRev \/ r.rev <= w.rev

=============================================================================
