[Русская версия](README.ru.md)

# Diadoc Register Reconciliation

Reconcile a local register against an inbox extract and preserve the amounts behind every exception.

```mermaid
flowchart TD
    A["Local and inbox registers"] --> B["Group amounts by document key"]
    B --> C{"Unique and equal?"}
    C -->|Yes| D["Count match"]
    C -->|No| E["Keep amounts and reason"]
    classDef source fill:#e0f2fe,stroke:#0284c7,color:#0c4a6e
    classDef check fill:#fef3c7,stroke:#d97706,color:#78350f
    classDef passed fill:#dcfce7,stroke:#16a34a,color:#14532d
    classDef review fill:#ffe4e6,stroke:#e11d48,color:#881337
    class A,B source
    class C check
    class D passed
    class E review
```

## Server-side example

Use a common string `DocKey` and numeric `Amount` in one currency. Each key gets one outcome. `MissingKey` takes priority, followed by `Duplicate`, `InboxOnly`, `LocalOnly` and `AmountMismatch`. Only equal, unique pairs increase `Matched`. Issue order is unspecified.

```bsl
LocalRows = New Array;
InboxRows = New Array;
Fields = "DocKey, Amount";
LocalRows.Add(New Structure(Fields, "A", 18));
LocalRows.Add(New Structure(Fields, "B", 10));
InboxRows.Add(New Structure(Fields, "A", 18));
InboxRows.Add(New Structure(Fields, "B", 10.01));
Report = DiadocReconcile.CompareRegisters(LocalRows, InboxRows);
```

**Expected result** — `Report.Matched = 1`. The only issue is `AmountMismatch` for `B`, with `LocalAmounts = [10]` and `InboxAmounts = [10.01]`.

## Run in 1C:Enterprise 8.3.27.1989

1. Create an empty sandbox infobase without a standard configuration. In Designer, add a common module named `DiadocReconcile`.
2. Enable **Server** and, for the client test entry point, **Server call**. Disable **Global**, client contexts, **External connection**, **Privileged** and return value reuse.
3. Paste [the module source](src/Module.bsl) into the common module. In the managed application module, create the startup event handler (`OnStart`) and insert the following line in its body.

```bsl
Message(String(DiadocReconcile.RunTests()));
```

4. Update the database configuration and start 1C:Enterprise. A successful run displays **7**. The first failed check raises an exception.

For server-only use, remove the startup test call and disable **Server call**.

## Scope

This standalone demo uses fictional normalized data. It makes no Diadoc API requests or database writes. The comparison is exact. The caller chooses the reporting period, currency and common document key. Duplicate amounts are retained individually.

[MIT License](LICENSE)
