-- Replace the single payment status (open / invoiced / paid) with two separate tracks:
-- Charged / Not charged and Receipt sent / Receipt not sent.
alter table public.loads add column if not exists charged boolean not null default false;
alter table public.loads add column if not exists charged_on date;
alter table public.loads add column if not exists receipt_sent boolean not null default false;
alter table public.loads add column if not exists receipt_sent_on date;

-- Map old statuses: paid -> charged; invoiced (or paid with an invoice date) -> receipt sent.
update public.loads set charged = true, charged_on = paid_on where status = 'paid';
update public.loads set receipt_sent = true, receipt_sent_on = invoiced_on
  where status = 'invoiced' or invoiced_on is not null;

alter table public.loads drop column status;
alter table public.loads drop column invoiced_on;
alter table public.loads drop column paid_on;
