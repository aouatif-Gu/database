"""
Lab 7 - Part 5: accessing the RLMS database from Python
(mysql-connector-python). Tasks 3 to 6.

Run:   pip install mysql-connector-python
       python rlms_app.py
"""
import mysql.connector
from mysql.connector import Error

DB_CONFIG = {
    "host": "localhost",
    "user": "root",
    "password": "password",
    "database": "rlms",
    "autocommit": True,      # every statement is its own transaction
}

LAB_NAME = "Physics Laboratory"           # task 3: program variable
RESTOCK_LAB, RESTOCK_CONS, RESTOCK_QTY = 1, 2, 1   # task 5 arguments


def task3_inservice_units(conn, lab_name):
    """Task 3: parameterized query (statement parameter for the lab name)."""
    print(f"== Task 3: InService units in '{lab_name}' ==")
    query = ("SELECT u.serialNo, m.commercialName "
             "FROM EquipmentUnit u "
             "JOIN EquipmentModel m ON m.modelId = u.modelId "
             "JOIN Laboratory l ON l.labId = u.labId "
             "WHERE l.name = %s AND u.status = 'InService' "
             "ORDER BY u.serialNo")
    cur = conn.cursor()
    cur.execute(query, (lab_name,))      # the driver binds the parameter
    for serial_no, model_name in cur:    # iterate over the result set
        print(f"  {serial_no:<4} {model_name}")
    cur.close()


def task4_low_stock(conn):
    """Task 4: query the LaboratoryStockSummary view."""
    print("== Task 4: LOW stock (view LaboratoryStockSummary) ==")
    cur = conn.cursor(dictionary=True)
    cur.execute("SELECT labName, consumableName, quantityOnHand, "
                "reorderThreshold, unitOfMeasure "
                "FROM LaboratoryStockSummary "
                "WHERE stockLevel = 'LOW' ORDER BY labId, consId")
    rows = cur.fetchall()
    for r in rows:
        print(f"  {r['labName']}: {r['consumableName']} "
              f"{r['quantityOnHand']} {r['unitOfMeasure']} "
              f"(threshold {r['reorderThreshold']})")
    if not rows:
        print("  (no LOW stock)")
    cur.close()


def task5_restock(conn, lab_id, cons_id, qty):
    """Task 5: call RestockLab through the stored-procedure interface."""
    print(f"== Task 5: CALL RestockLab({lab_id}, {cons_id}, {qty}) ==")
    cur = conn.cursor()
    result = cur.callproc("RestockLab", (lab_id, cons_id, qty, 0))
    print(f"  newQuantity = {result[3]}")   # value of the OUT parameter
    cur.close()


def task6_trigger_error(conn):
    """Task 6: an INSERT rejected by the certification trigger (CE5-CE6)."""
    print("== Task 6: INSERT rejected by the certification trigger ==")
    cur = conn.cursor()
    try:
        # reservation 11 was made by Mehdi Ouazzani, who lacks C2;
        # U4 is a Fluke 1524, which requires C1 and C2
        cur.execute("INSERT INTO Reserves (resId, serialNo) VALUES (%s, %s)",
                    (11, "U4"))
        print("  unexpected: the row was inserted")
    except Error as err:
        print(f"  rejected by the database (error {err.errno}, "
              f"SQLSTATE {err.sqlstate}): {err.msg}")
    finally:
        cur.close()


def main():
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
    except Error as err:
        print(f"Cannot connect to the RLMS database: {err.msg}")
        return
    tasks = [
        lambda: task3_inservice_units(conn, LAB_NAME),
        lambda: task4_low_stock(conn),
        lambda: task5_restock(conn, RESTOCK_LAB, RESTOCK_CONS, RESTOCK_QTY),
        lambda: task6_trigger_error(conn),
    ]
    for task in tasks:
        try:
            task()
        except Error as err:          # any other database error: report it
            print(f"  database error {err.errno} (SQLSTATE {err.sqlstate}): "
                  f"{err.msg}")
    conn.close()
    print("Program finished normally.")


if __name__ == "__main__":
    main()
