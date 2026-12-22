# KaalmoFund

**Micro-finance management system** (*Nidaamka Maalgelinta Yar-Yar*) for member savings, loans, investments and collections. It is a single-file web app with a Somali interface and an optional Supabase backend.

## Features

- **Members:** profiles with contacts, ID number, occupation, photo and status
- **Savings:** deposits and withdrawals, with balance checks and receipts
- **Loans:** flat monthly interest, installment schedules, guarantor details and documents
- **Investments:** company-funded projects, repaid with profit in installments
- **Approvals:** officers submit loans and investments, and an admin approves or rejects them
- **Collections:** due, overdue, today and next-7-days views
- **WhatsApp:** receipts, payment reminders and statements
- **Reports:** transactions, loans, member balances and outstanding amounts, exported to PDF or Excel
- **Documents:** PDF and image uploads (up to 1.5 MB each)
- **Backup:** JSON export and restore

Payment methods recorded: Cash, EVC Plus, eDahab, Zaad and Bank. These are labels only, with no payment gateway integration.

## User roles

| Role | Access |
|---|---|
| Admin | Everything, including approvals, users and settings |
| Investment Officer | Members, loan and investment requests, documents, reports |
| Cashier | Members, deposits, withdrawals, collections, reports |
| Treasurer | Loans, collections, investments and reports (oversight) |
| Subscriber (member) | Own dashboard, profile, documents and statement |

## Tech stack

- HTML, CSS and vanilla JavaScript (no build step)
- Browser `localStorage` for local data
- Supabase (Auth, Postgres, Edge Functions) for cloud mode
- [jsPDF](https://github.com/parallax/jsPDF), jsPDF-AutoTable and [SheetJS](https://sheetjs.com/) from CDN

## Getting started

Open `KaalmoFund.html` in a modern browser. An internet connection is needed for fonts, exports and cloud mode.

### Local demo mode

Set `SUPA_KEY` to an empty string in the file, then open it in a fresh browser profile (or clear the site data).

| Username | Password | Role |
|---|---|---|
| `admin` | `admin123` | Admin |
| `staff` | `staff123` | Cashier |
| `maxamed` | `member123` | Subscriber |

These accounts are for testing only.

### Cloud mode (Supabase)

1. Create a Supabase project.
2. Put your project URL and **publishable** key in `SUPA_URL` and `SUPA_KEY`. Never use a secret key.
3. Run this in the SQL Editor:

```sql
create table if not exists kaalmofund_state (
  id int primary key,
  data jsonb not null,
  updated_at timestamptz default now()
);
alter table kaalmofund_state enable row level security;
revoke all on table kaalmofund_state from anon;
grant usage on schema public to authenticated;
grant select, insert, update on table kaalmofund_state to authenticated;
drop policy if exists "kf_all" on kaalmofund_state;
drop policy if exists "kf_staff" on kaalmofund_state;
create policy "kf_staff" on kaalmofund_state
  for all to authenticated
  using ((auth.jwt()->'app_metadata'->>'role') in ('admin','officer','cashier','treasurer','staff'))
  with check ((auth.jwt()->'app_metadata'->>'role') in ('admin','officer','cashier','treasurer','staff'));
```

4. Create the first admin under **Authentication → Users**, and set `"role": "admin"` in that user's `app_metadata`.
5. Deploy the two server components the app calls (**not included in this repository**):
   - Edge Function `kf-users`: lists, creates and deletes users
   - RPC `kf_my_data`: returns only the signed-in subscriber's own records

Subscriber accounts also need `member_id` in `app_metadata`.

## Known limitations

- Role permissions are enforced in the browser. In cloud mode, any staff role allowed by the policy can modify the whole dataset through the API.
- All data, including uploaded documents, is stored in one JSON record, which limits scalability and concurrent use.
- Subscriber document uploads are not saved to the cloud under the policy above.
- Local mode stores passwords in plain text and is not suitable for real customer data.

