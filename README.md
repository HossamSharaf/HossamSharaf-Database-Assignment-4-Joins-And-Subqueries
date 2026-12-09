## Details
# Name :Hossam Shawky Sharaf Eldein
# Group : 3

## How to Run the Scripts

### Prerequisites
- **SQL Server** (2019 or later / SQL Server Express)
- **SQL Server Management Studio (SSMS)** or **`sqlcmd`** CLI utility
- The **`LmsTrainingLab1`** database restored on your local SQL Server instance

### Option 1: Using SQL Server Management Studio (SSMS)
1. Open **SSMS** and connect to your SQL Server instance (e.g., `.\SQLEXPRESS`).
2. Press **`Ctrl + O`** (or navigate to **File → Open → File...**) and open `solutions.sql`.
3. Select **`LmsTrainingLab1`** from the database dropdown in the toolbar, or run:
   ```sql
   USE LmsTrainingLab1;
   GO
   ```
4. Press **`F5`** (or click **Execute**) to run the entire script.
   - *To run an individual task:* Highlight the specific query block from `-- Task XX` to its closing `;` and press **`F5`**.

### Option 2: Using `sqlcmd` (Command Line)
Execute the full script directly from PowerShell or Command Prompt:

```bash
sqlcmd -S .\SQLEXPRESS -d LmsTrainingLab1 -E -i "solutions.sql"
```

- `-S`: SQL Server instance name (adjust if using a default instance)
- `-d`: Target database (`LmsTrainingLab1`)
- `-E`: Windows Authentication
- `-i`: Path to the `.sql` file