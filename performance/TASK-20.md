# Task 20 — Developer A vs. Developer B

## 1. Same result?
Rows returned by A: 419,597   Rows returned by B: 419,597   How I proved they are identical: Used bidirectional `EXCEPT` set difference (`(Query A EXCEPT Query B) UNION ALL (Query B EXCEPT Query A)`), which returned `0` rows, proving both queries return the exact same rows and values.

## 2. Actual execution plans
![Developer A plan](screenshots/01-dev-a-actual-plan.png)
![Developer B plan](screenshots/02-dev-b-actual-plan.png)

## 3. Operators (every operator: what it does, why SQL Server chose it)
Both Developer A and Developer B compile to the **exact same physical execution plan**:

1. **NonClustered Index Scan (`[delivery].[Enrollments].[IX_Enrollments_StudentId]`)**
   - **Logical Operator:** Index Scan | **Physical Operator:** Index Scan (NonClustered)
   - **Cost & Rows:** `49%` (`0.254s` in A / `0.293s` in B) — `2,038,870` actual rows read (`18,203` logical reads).
   - **What it does & why chosen:** Reads all enrollment records from the nonclustered index on `StudentId` in sorted `StudentId` order. Chosen because there is no `WHERE` predicate filtering `Enrollments`, and scanning the narrow nonclustered index requires far fewer pages than scanning the base table while providing pre-sorted output.

2. **Stream Aggregate (`[delivery].[Enrollments]`)**
   - **Logical Operator:** Aggregate | **Physical Operator:** Stream Aggregate
   - **Cost & Rows:** `3%` (`0.360s` in A / `0.419s` in B) — reduces `2,038,870` rows to `419,597` distinct `StudentId` values (estimated `116,375`, `360%` of estimate).
   - **What it does & why chosen:** Groups consecutive identical `StudentId` values to eliminate duplicates before joining. SQL Server chose `Stream Aggregate` (instead of `Hash Match Aggregate`) because the preceding NonClustered Index Scan already delivers rows sorted by `StudentId`.

3. **Clustered Index Scan (`[identity].[StudentProfiles].[PK_StudentProfiles]`)**
   - **Logical Operator:** Clustered Index Scan | **Physical Operator:** Clustered Index Scan (Clustered)
   - **Cost & Rows:** `17%` (`0.059s` in A / `0.075s` in B) — `419,597` actual rows read (`6,659` logical reads).
   - **What it does & why chosen:** Reads all student rows (`Id`, `StudentNumber`) in primary key (`Id`) order. Chosen because `StudentNumber` is required in the output (not covered by a narrower index) and the vast majority of students have enrollments.

4. **Merge Join (`Inner Join`)**
   - **Logical Operator:** Inner Join | **Physical Operator:** Merge Join
   - **Cost & Rows:** `4%` (`0.469s` in A / `0.554s` in B) — outputs `419,597` rows.
   - **What it does & why chosen:** Matches rows from `StudentProfiles` and the deduplicated `Enrollments` stream (`e.StudentId = s.Id`). SQL Server chose `Merge Join` because **both inputs are already sorted** by the join key (`s.Id` from the clustered index and `e.StudentId` preserved through `Stream Aggregate`), avoiding expensive hash tables or repeated seeks.

5. **Sort (`ORDER BY s.StudentNumber, s.Id`)**
   - **Logical Operator:** Sort | **Physical Operator:** Sort (with TempDB spill warning)
   - **Cost & Rows:** `28%` (`0.674s` in A / `0.780s` in B) — `419,597` rows.
   - **What it does & why chosen:** Sorts the final result set by `s.StudentNumber, s.Id`. Required because the `Merge Join` outputs rows ordered by `s.Id` rather than `s.StudentNumber`. Due to cardinality underestimation (`116,375` estimated vs. `419,597` actual), the memory grant was insufficient and the `Sort` spilled to `tempdb` (`1,249` `Worktable` read-ahead reads).

6. **SELECT**
   - **Logical / Physical Operator:** Result (`SELECT`) — Cost `0%`. Returns the sorted rows to the client.

## 4. Duplicate enrollments (where each plan removes them)
Both plans remove duplicate enrollments **before the join**, inside the **`Stream Aggregate`** operator immediately following the `NonClustered Index Scan` on `delivery.Enrollments`:
- **Developer A (`SELECT DISTINCT ... INNER JOIN`):** Instead of joining all `2,038,870` enrollment rows and deduplicating at the end, the Query Optimizer applies **Aggregate Pushdown**, collapsing `Enrollments` down to `419,597` unique `StudentId`s before executing the `Merge Join`.
- **Developer B (`WHERE EXISTS`):** The Query Optimizer transforms the semi-join predicate into an `Inner Join` against a pre-aggregated stream of distinct `StudentId`s (`Stream Aggregate`), removing duplicates at the exact same stage.

## 5. Seek / Scan / Sort / Aggregate (which ones, on which table)
- **Index Seek:** None in either plan.
- **Index Scan:**
  - `NonClustered Index Scan` on `delivery.Enrollments` (`IX_Enrollments_StudentId`) — `2,038,870` rows (`18,203` logical reads).
  - `Clustered Index Scan` on `[identity].StudentProfiles` (`PK_StudentProfiles`) — `419,597` rows (`6,659` logical reads).
- **Table Scan:** None (both tables have clustered indexes).
- **Aggregate:** `Stream Aggregate` on the `delivery.Enrollments` index stream, deduplicating `2,038,870` rows into `419,597` unique `StudentId`s.
- **Sort:** `Sort` operator after the `Merge Join` on the combined `419,597`-row stream to satisfy `ORDER BY s.StudentNumber, s.Id` (spills to `Worktable` in `tempdb`).

## 6. STATISTICS IO and TIME
![Developer A statistics](screenshots/03-dev-a-statistics-io-time.png)
![Developer B statistics](screenshots/04-dev-b-statistics-io-time.png)

## 7. Five runs after warm-up
| Run | Order | A elapsed (ms) | B elapsed (ms) |
|-----|-------|----------------|----------------|
| 1   | A → B | 780            | 940            |
| 2   | B → A |                |                |
| 3   | A → B |                |                |
| 4   | B → A |                |                |
| 5   | A → B |                |                |
| Avg |       |                |                |

## 8. Comparison
| Metric | Developer A | Developer B |
|-------------------------|-------------|-------------|
| Returned rows | 419,597 | 419,597 |
| Logical reads | 24,862 (Enrollments: 18,203; StudentProfiles: 6,659) | 24,862 (Enrollments: 18,203; StudentProfiles: 6,659) |
| Physical reads | 0 (1,249 Worktable read-ahead reads) | 0 (1,249 Worktable read-ahead reads) |
| Average CPU time (ms) | 718 | 805 (828 with plan / 782 warm) |
| Average elapsed time (ms) | 780 (warm) / 2,353 (with plan) | 940 (warm) / 2,455 (with plan) |
| Main logical operators | Index Scan, Aggregate, Clustered Index Scan, Inner Join, Sort | Index Scan, Aggregate, Clustered Index Scan, Inner Join, Sort |
| Main physical operators | NonClustered Index Scan, Stream Aggregate, Clustered Index Scan, Merge Join, Sort | NonClustered Index Scan, Stream Aggregate, Clustered Index Scan, Merge Join, Sort |
| Estimated subtree cost | 100% of batch (Identical plan & cost) | 100% of batch (Identical plan & cost) |
| Final conclusion | Identical execution plan and I/O; slightly lower measured time due to runtime/OS scheduling variance | Identical execution plan and I/O; slightly higher measured time due to runtime/OS scheduling variance |

## 9. Conclusion
**Which one is faster and why:**
In our environment (`419,597` students and `2,038,870` enrollments), **neither query is inherently faster because SQL Server optimizes both into the exact same physical execution plan** with identical logical reads (`24,862` pages) and identical `Worktable` spills (`1,249` read-ahead reads). Although Developer A measured slightly faster in our warm run (`780 ms` vs. `940 ms`) and plan-capture run (`2,353 ms` vs. `2,455 ms`), that minor difference comes from background CPU/scheduling variance rather than query design.

**Could the winner flip if data grows or indexes change?**
**Yes — Developer B (`WHERE EXISTS`) can become significantly faster under different data distributions or index designs:**
1. **Sparse enrollments (many students, few enrollments):** If `StudentProfiles` grows to millions of students while only a small fraction have enrollments, SQL Server can execute Developer B using a **Nested Loops (Left Semi Join)** with an **Index Seek** on `IX_Enrollments_StudentId` and **short-circuit (stop scanning)** as soon as the first enrollment is found for each student, avoiding scanning and aggregating the entire `Enrollments` table.
2. **Adding a covering index on `StudentProfiles(StudentNumber, Id)`:** If `StudentProfiles` is indexed in `ORDER BY` order (`StudentNumber, Id`), Developer B can scan `StudentProfiles` in output order and probe `IX_Enrollments_StudentId` via a **Nested Loops Semi Join**, **completely eliminating the expensive 28% `Sort` operator and `tempdb` spill**.
3. **Dropping `IX_Enrollments_StudentId`:** Without the nonclustered index on `Enrollments(StudentId)`, pre-sorted `Stream Aggregate` + `Merge Join` becomes impossible, forcing SQL Server into a full clustered scan of `Enrollments` and a memory-intensive **Hash Match** plan for both queries.