-- ============================================================
-- FLUXO CONTÁBIL — Tabela de TAREFAS DA EQUIPE
-- Como usar: Supabase → SQL Editor → New query → cole tudo → Run.
-- Pode rodar mais de uma vez sem problema. Custo: R$ 0.
-- ============================================================

do $$
declare
  tipo_id_cliente text;
begin
  -- Usa o mesmo tipo do ID da tabela clientes (uuid, bigint...)
  select format_type(a.atttypid, a.atttypmod) into tipo_id_cliente
  from pg_attribute a
  where a.attrelid = 'public.clientes'::regclass and a.attname = 'id';

  execute format($f$
    create table if not exists public.tarefas (
      id           uuid primary key default gen_random_uuid(),
      usuario_id   uuid not null default auth.uid() references auth.users(id) on delete cascade,
      titulo       text not null,
      cliente_id   %s references public.clientes(id) on delete set null,
      responsavel  text,
      prazo        date not null,
      prioridade   text not null default 'normal' check (prioridade in ('urgente','normal','baixa')),
      status       text not null default 'a_fazer' check (status in ('a_fazer','fazendo','feita')),
      repetir      text not null default 'nao' check (repetir in ('nao','mensal')),
      obs          text,
      concluida_em timestamptz,
      criado_em    timestamptz not null default now()
    )
  $f$, tipo_id_cliente);
end $$;

create index if not exists tarefas_usuario_prazo_idx on public.tarefas (usuario_id, prazo);

-- Segurança: cada escritório só vê e mexe nas próprias tarefas
alter table public.tarefas enable row level security;

drop policy if exists "tarefas_select_proprias" on public.tarefas;
drop policy if exists "tarefas_insert_proprias" on public.tarefas;
drop policy if exists "tarefas_update_proprias" on public.tarefas;
drop policy if exists "tarefas_delete_proprias" on public.tarefas;

create policy "tarefas_select_proprias" on public.tarefas
  for select using (auth.uid() = usuario_id);
create policy "tarefas_insert_proprias" on public.tarefas
  for insert with check (auth.uid() = usuario_id);
create policy "tarefas_update_proprias" on public.tarefas
  for update using (auth.uid() = usuario_id) with check (auth.uid() = usuario_id);
create policy "tarefas_delete_proprias" on public.tarefas
  for delete using (auth.uid() = usuario_id);
