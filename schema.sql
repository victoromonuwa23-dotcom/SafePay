-- ============================================================
-- SafePay — Initial Database Schema
-- Run this ONCE in Supabase → SQL Editor → New Query → Run
-- ============================================================

-- 1. PROFILES (extends Supabase auth.users with app-specific fields)
create table profiles (
  id uuid references auth.users(id) on delete cascade primary key,
  full_name text,
  email text,
  phone text,
  role text default 'user' check (role in ('user', 'admin')),
  trust_score int default 50,
  created_at timestamptz default now()
);

-- 2. ESCROWS (a deal between a buyer and seller)
create table escrows (
  id uuid default gen_random_uuid() primary key,
  buyer_id uuid references profiles(id) not null,
  seller_id uuid references profiles(id) not null,
  title text not null,
  description text,
  amount numeric(12,2) not null check (amount > 0),
  currency text default 'NGN',
  status text default 'draft' check (
    status in ('draft','pending','funded','active','delivered','completed','cancelled','refunded','disputed')
  ),
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- 3. TRANSACTIONS (the money ledger — source of truth for every fund movement)
create table transactions (
  id uuid default gen_random_uuid() primary key,
  escrow_id uuid references escrows(id) on delete cascade not null,
  type text not null check (type in ('deposit','release','refund')),
  amount numeric(12,2) not null,
  paystack_reference text,
  status text default 'pending' check (status in ('pending','success','failed')),
  created_at timestamptz default now()
);

-- 4. MESSAGES (chat between buyer/seller on an escrow)
create table messages (
  id uuid default gen_random_uuid() primary key,
  escrow_id uuid references escrows(id) on delete cascade not null,
  sender_id uuid references profiles(id) not null,
  content text,
  file_url text,
  read boolean default false,
  created_at timestamptz default now()
);

-- 5. AGREEMENTS (digital contract tied to an escrow)
create table agreements (
  id uuid default gen_random_uuid() primary key,
  escrow_id uuid references escrows(id) on delete cascade not null,
  content text not null,
  accepted_by_buyer boolean default false,
  accepted_by_seller boolean default false,
  pdf_url text,
  created_at timestamptz default now()
);

-- 6. DISPUTES
create table disputes (
  id uuid default gen_random_uuid() primary key,
  escrow_id uuid references escrows(id) on delete cascade not null,
  raised_by uuid references profiles(id) not null,
  reason text not null,
  evidence_urls text[],
  status text default 'open' check (status in ('open','under_review','resolved')),
  resolution text,
  created_at timestamptz default now()
);

-- 7. NOTIFICATIONS
create table notifications (
  id uuid default gen_random_uuid() primary key,
  user_id uuid references profiles(id) not null,
  title text not null,
  body text,
  read boolean default false,
  created_at timestamptz default now()
);

-- ============================================================
-- ROW LEVEL SECURITY — locks every table down so users can only
-- see/touch their own data. This is the part that keeps money safe.
-- ============================================================

alter table profiles enable row level security;
alter table escrows enable row level security;
alter table transactions enable row level security;
alter table messages enable row level security;
alter table agreements enable row level security;
alter table disputes enable row level security;
alter table notifications enable row level security;

-- Profiles: anyone logged in can read basic profiles, only owner can edit
create policy "profiles are viewable by authenticated users"
  on profiles for select using (auth.role() = 'authenticated');
create policy "users can update own profile"
  on profiles for update using (auth.uid() = id);
create policy "users can insert own profile"
  on profiles for insert with check (auth.uid() = id);

-- Escrows: only buyer or seller involved can see/edit their escrow
create policy "buyer or seller can view escrow"
  on escrows for select using (auth.uid() = buyer_id or auth.uid() = seller_id);
create policy "buyer can create escrow"
  on escrows for insert with check (auth.uid() = buyer_id);
create policy "buyer or seller can update escrow"
  on escrows for update using (auth.uid() = buyer_id or auth.uid() = seller_id);

-- Transactions: only visible to the buyer/seller of the related escrow
create policy "parties can view transactions"
  on transactions for select using (
    exists (
      select 1 from escrows
      where escrows.id = transactions.escrow_id
      and (escrows.buyer_id = auth.uid() or escrows.seller_id = auth.uid())
    )
  );

-- Messages: only visible to the buyer/seller of the related escrow
create policy "parties can view messages"
  on messages for select using (
    exists (
      select 1 from escrows
      where escrows.id = messages.escrow_id
      and (escrows.buyer_id = auth.uid() or escrows.seller_id = auth.uid())
    )
  );
create policy "parties can send messages"
  on messages for insert with check (
    auth.uid() = sender_id and exists (
      select 1 from escrows
      where escrows.id = messages.escrow_id
      and (escrows.buyer_id = auth.uid() or escrows.seller_id = auth.uid())
    )
  );

-- Agreements: same access rule as escrows
create policy "parties can view agreements"
  on agreements for select using (
    exists (
      select 1 from escrows
      where escrows.id = agreements.escrow_id
      and (escrows.buyer_id = auth.uid() or escrows.seller_id = auth.uid())
    )
  );

-- Disputes: same access rule as escrows
create policy "parties can view disputes"
  on disputes for select using (
    exists (
      select 1 from escrows
      where escrows.id = disputes.escrow_id
      and (escrows.buyer_id = auth.uid() or escrows.seller_id = auth.uid())
    )
  );
create policy "parties can raise disputes"
  on disputes for insert with check (
    auth.uid() = raised_by and exists (
      select 1 from escrows
      where escrows.id = disputes.escrow_id
      and (escrows.buyer_id = auth.uid() or escrows.seller_id = auth.uid())
    )
  );

-- Notifications: only the owning user can see their own
create policy "users see own notifications"
  on notifications for select using (auth.uid() = user_id);

-- ============================================================
-- Auto-create a profile row whenever someone signs up
-- ============================================================
create function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, full_name, email)
  values (new.id, new.raw_user_meta_data->>'full_name', new.email);
  return new;
end;
$$ language plpgsql security definer;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ============================================================
-- Enable Realtime on the messages table so chat updates live
-- ============================================================
alter publication supabase_realtime add table messages;
