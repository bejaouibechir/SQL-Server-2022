"""Démonstration d'un rôle d'application SQL Server avec Tkinter.

Les mots de passe ne sont jamais enregistrés dans le code. Ils sont saisis dans
l'interface ou fournis par variables d'environnement pour le test automatisé.
"""

from __future__ import annotations

import argparse
import os
import sys
import tkinter as tk
from dataclasses import dataclass
from tkinter import messagebox, ttk
from typing import Any, Iterable

import pyodbc


# Un rôle d'application modifie l'état de la session. Pour ce laboratoire, on
# désactive le pooling afin qu'une connexion activée ne soit jamais réutilisée.
pyodbc.pooling = False


DEFAULT_SERVER = r"DESKTOP-463V422\FIRST"
DEFAULT_DATABASE = "AdventureWorks2022"
DEFAULT_LOGIN = "LoginAtelierAppRole"
DEFAULT_APP_ROLE = "RoleApplicationVentes"
DEFAULT_DRIVER = "ODBC Driver 18 for SQL Server"


def sql_unicode_literal(value: str) -> str:
    """Construit un littéral T-SQL Unicode en échappant les apostrophes.

    sp_setapprole doit être exécutée au niveau ad hoc et refuse un appel RPC
    préparé. Les valeurs ne peuvent donc pas être passées avec des marqueurs ?.
    """

    return "N'" + value.replace("'", "''") + "'"


@dataclass
class ConnectionSettings:
    server: str
    database: str
    login: str
    password: str
    app_role: str
    app_role_password: str
    driver: str = DEFAULT_DRIVER


class SqlSession:
    def __init__(self) -> None:
        self.connection: pyodbc.Connection | None = None
        self.cookie: bytes | None = None

    @property
    def connected(self) -> bool:
        return self.connection is not None

    @property
    def role_active(self) -> bool:
        return self.cookie is not None

    def connect(self, settings: ConnectionSettings) -> None:
        self.close()
        connection_string = (
            f"DRIVER={{{settings.driver}}};"
            f"SERVER={settings.server};"
            f"DATABASE={settings.database};"
            f"UID={settings.login};"
            f"PWD={settings.password};"
            "Encrypt=yes;"
            "TrustServerCertificate=yes;"
            "Connection Timeout=10;"
        )
        self.connection = pyodbc.connect(connection_string, autocommit=True)
        self.cookie = None

    def close(self) -> None:
        if self.connection is not None:
            try:
                if self.cookie is not None:
                    self.deactivate_role()
            finally:
                self.connection.close()
        self.connection = None
        self.cookie = None

    def _require_connection(self) -> pyodbc.Connection:
        if self.connection is None:
            raise RuntimeError("Connectez-vous d'abord à SQL Server.")
        return self.connection

    def current_context(self) -> tuple[str, str, str]:
        cn = self._require_connection()
        row = cn.cursor().execute(
            """
            SELECT
                ORIGINAL_LOGIN(),
                SUSER_SNAME(),
                USER_NAME();
            """
        ).fetchone()
        return str(row[0]), str(row[1]), str(row[2])

    def activate_role(self, role_name: str, password: str) -> None:
        cn = self._require_connection()
        if self.cookie is not None:
            raise RuntimeError("Le rôle d'application est déjà actif.")

        role_literal = sql_unicode_literal(role_name)
        password_literal = sql_unicode_literal(password)
        statement = f"""
            SET NOCOUNT ON;
            DECLARE @cookie varbinary(8000);
            EXEC sys.sp_setapprole
                @rolename = {role_literal},
                @password = {password_literal},
                @fCreateCookie = 1,
                @cookie = @cookie OUTPUT;
            SELECT @cookie;
            """
        row = cn.cursor().execute(statement).fetchone()

        if row is None or row[0] is None:
            raise RuntimeError("SQL Server n'a pas retourné le cookie du rôle.")
        self.cookie = bytes(row[0])

    def deactivate_role(self) -> None:
        cn = self._require_connection()
        if self.cookie is None:
            return

        cookie_literal = "0x" + self.cookie.hex()
        cn.cursor().execute(
            f"""
            DECLARE @cookie varbinary(8000) = {cookie_literal};
            EXEC sys.sp_unsetapprole @cookie = @cookie;
            """
        )
        self.cookie = None

    def load_customers(self, limit: int = 10) -> list[tuple[Any, ...]]:
        cn = self._require_connection()
        return list(
            cn.cursor().execute(
                f"""
                SELECT TOP ({int(limit)})
                    CustomerID,
                    AccountNumber,
                    StoreID,
                    TerritoryID
                FROM Sales.Customer
                ORDER BY CustomerID;
                """
            ).fetchall()
        )

    def load_orders(self, limit: int = 10) -> list[tuple[Any, ...]]:
        cn = self._require_connection()
        return list(
            cn.cursor().execute(
                f"""
                SELECT TOP ({int(limit)})
                    SalesOrderID,
                    OrderDate,
                    CustomerID,
                    TotalDue
                FROM Sales.SalesOrderHeader
                ORDER BY SalesOrderID;
                """
            ).fetchall()
        )


class ApplicationRoleDemo(tk.Tk):
    def __init__(self) -> None:
        super().__init__()
        self.title("SQL Server 2022 — rôle d'application")
        self.geometry("980x650")
        self.minsize(900, 580)
        self.session = SqlSession()

        self.server_var = tk.StringVar(value=DEFAULT_SERVER)
        self.database_var = tk.StringVar(value=DEFAULT_DATABASE)
        self.login_var = tk.StringVar(value=DEFAULT_LOGIN)
        self.sql_password_var = tk.StringVar()
        self.role_var = tk.StringVar(value=DEFAULT_APP_ROLE)
        self.role_password_var = tk.StringVar()
        self.status_var = tk.StringVar(value="Déconnecté")
        self.context_var = tk.StringVar(value="Contexte : —")

        self._build_ui()
        self.protocol("WM_DELETE_WINDOW", self._on_close)

    def _build_ui(self) -> None:
        root = ttk.Frame(self, padding=12)
        root.pack(fill="both", expand=True)

        connection = ttk.LabelFrame(root, text="Connexion SQL Server", padding=10)
        connection.pack(fill="x")

        fields = [
            ("Serveur", self.server_var, False),
            ("Base", self.database_var, False),
            ("Login SQL", self.login_var, False),
            ("Mot de passe SQL", self.sql_password_var, True),
            ("Rôle d'application", self.role_var, False),
            ("Secret du rôle", self.role_password_var, True),
        ]

        for index, (label, variable, secret) in enumerate(fields):
            row, column = divmod(index, 3)
            base_column = column * 2
            ttk.Label(connection, text=label).grid(
                row=row,
                column=base_column,
                sticky="w",
                padx=(0, 6),
                pady=5,
            )
            ttk.Entry(
                connection,
                textvariable=variable,
                show="•" if secret else "",
                width=28,
            ).grid(
                row=row,
                column=base_column + 1,
                sticky="ew",
                padx=(0, 14),
                pady=5,
            )

        for column in (1, 3, 5):
            connection.columnconfigure(column, weight=1)

        actions = ttk.Frame(root, padding=(0, 10))
        actions.pack(fill="x")
        ttk.Button(actions, text="1. Connecter", command=self.connect).pack(
            side="left", padx=4
        )
        ttk.Button(
            actions,
            text="2. Tester l'accès direct",
            command=self.test_direct_access,
        ).pack(side="left", padx=4)
        ttk.Button(
            actions,
            text="3. Activer le rôle",
            command=self.activate_role,
        ).pack(side="left", padx=4)
        ttk.Button(
            actions,
            text="4. Désactiver le rôle",
            command=self.deactivate_role,
        ).pack(side="left", padx=4)
        ttk.Button(actions, text="Déconnecter", command=self.disconnect).pack(
            side="right", padx=4
        )

        data_actions = ttk.Frame(root)
        data_actions.pack(fill="x", pady=(0, 8))
        ttk.Button(
            data_actions,
            text="Afficher 10 clients",
            command=self.show_customers,
        ).pack(side="left", padx=4)
        ttk.Button(
            data_actions,
            text="Afficher 10 commandes",
            command=self.show_orders,
        ).pack(side="left", padx=4)

        status = ttk.LabelFrame(root, text="État de la session", padding=8)
        status.pack(fill="x", pady=(0, 8))
        ttk.Label(status, textvariable=self.status_var).pack(anchor="w")
        ttk.Label(status, textvariable=self.context_var).pack(anchor="w")

        columns = ("c1", "c2", "c3", "c4")
        self.tree = ttk.Treeview(root, columns=columns, show="headings", height=16)
        for column in columns:
            self.tree.heading(column, text=column)
            self.tree.column(column, width=180, anchor="center")
        self.tree.pack(fill="both", expand=True)

    def _settings(self) -> ConnectionSettings:
        return ConnectionSettings(
            server=self.server_var.get().strip(),
            database=self.database_var.get().strip(),
            login=self.login_var.get().strip(),
            password=self.sql_password_var.get(),
            app_role=self.role_var.get().strip(),
            app_role_password=self.role_password_var.get(),
        )

    def _refresh_context(self) -> None:
        original, login, user = self.session.current_context()
        self.context_var.set(
            f"Connexion initiale : {original} | Login : {login} | User : {user}"
        )

    def _show_rows(self, headers: Iterable[str], rows: Iterable[tuple[Any, ...]]) -> None:
        for item in self.tree.get_children():
            self.tree.delete(item)
        for column, header in zip(self.tree["columns"], headers):
            self.tree.heading(column, text=header)
        for row in rows:
            self.tree.insert("", "end", values=tuple(row))

    def connect(self) -> None:
        try:
            self.session.connect(self._settings())
            self.status_var.set("Connecté — rôle d'application inactif")
            self._refresh_context()
        except Exception as exc:
            messagebox.showerror("Connexion impossible", str(exc))

    def disconnect(self) -> None:
        try:
            self.session.close()
            self.status_var.set("Déconnecté")
            self.context_var.set("Contexte : —")
        except Exception as exc:
            messagebox.showerror("Déconnexion", str(exc))

    def test_direct_access(self) -> None:
        try:
            self.session.load_customers(1)
        except pyodbc.Error as exc:
            self.status_var.set("Accès direct refusé : comportement attendu")
            messagebox.showinfo(
                "Résultat attendu",
                "La connexion fonctionne, mais SELECT sur Sales.Customer est refusé.\n\n"
                + str(exc),
            )
            return
        messagebox.showwarning(
            "Permission inattendue",
            "La lecture directe a réussi. Vérifiez les permissions du login et de public.",
        )

    def activate_role(self) -> None:
        settings = self._settings()
        try:
            self.session.activate_role(settings.app_role, settings.app_role_password)
            self.status_var.set("Rôle d'application actif")
            self._refresh_context()
        except Exception as exc:
            messagebox.showerror("Activation impossible", str(exc))

    def deactivate_role(self) -> None:
        try:
            self.session.deactivate_role()
            self.status_var.set("Rôle désactivé — permissions initiales restaurées")
            self._refresh_context()
        except Exception as exc:
            messagebox.showerror("Désactivation impossible", str(exc))

    def show_customers(self) -> None:
        try:
            rows = self.session.load_customers()
            self._show_rows(
                ("CustomerID", "AccountNumber", "StoreID", "TerritoryID"),
                rows,
            )
        except Exception as exc:
            messagebox.showerror("Lecture impossible", str(exc))

    def show_orders(self) -> None:
        try:
            rows = self.session.load_orders()
            self._show_rows(
                ("SalesOrderID", "OrderDate", "CustomerID", "TotalDue"),
                rows,
            )
        except Exception as exc:
            messagebox.showerror("Lecture impossible", str(exc))

    def _on_close(self) -> None:
        try:
            self.session.close()
        finally:
            self.destroy()


def settings_from_environment() -> ConnectionSettings:
    return ConnectionSettings(
        server=os.getenv("LAB_SQL_SERVER", DEFAULT_SERVER),
        database=os.getenv("LAB_SQL_DATABASE", DEFAULT_DATABASE),
        login=os.getenv("LAB_SQL_LOGIN", DEFAULT_LOGIN),
        password=os.getenv("LAB_SQL_PASSWORD", ""),
        app_role=os.getenv("LAB_APPROLE_NAME", DEFAULT_APP_ROLE),
        app_role_password=os.getenv("LAB_APPROLE_PASSWORD", ""),
    )


def run_smoke_test() -> int:
    settings = settings_from_environment()
    if not settings.password or not settings.app_role_password:
        print(
            "Définissez LAB_SQL_PASSWORD et LAB_APPROLE_PASSWORD.",
            file=sys.stderr,
        )
        return 2

    session = SqlSession()
    try:
        session.connect(settings)
        print(f"Connexion initiale : {session.current_context()}")

        try:
            session.load_customers(1)
        except pyodbc.Error:
            print("Accès direct : REFUSÉ (attendu)")
        else:
            print("Accès direct : AUTORISÉ (inattendu)", file=sys.stderr)
            return 3

        session.activate_role(settings.app_role, settings.app_role_password)
        context = session.current_context()
        rows = session.load_customers(2)
        print(f"Contexte après activation : {context}")
        print(f"Lecture avec rôle : {len(rows)} ligne(s)")
        if context[2] != settings.app_role or not rows:
            return 4

        session.deactivate_role()
        print(f"Contexte restauré : {session.current_context()}")

        try:
            session.load_customers(1)
        except pyodbc.Error:
            print("Accès après désactivation : REFUSÉ (attendu)")
        else:
            print("Accès après désactivation : AUTORISÉ (inattendu)", file=sys.stderr)
            return 5

        print("SMOKE_TEST=OK")
        return 0
    finally:
        session.close()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--smoke-test",
        action="store_true",
        help="Valide le scénario sans ouvrir l'interface.",
    )
    args = parser.parse_args()

    if args.smoke_test:
        return run_smoke_test()

    app = ApplicationRoleDemo()
    app.mainloop()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
