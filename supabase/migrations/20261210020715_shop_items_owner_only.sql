-- 8.5.3절: shop_items를 로그인한 사용자가 자기 항목만 다루게 바꿈
-- Supabase MCP의 apply_migration으로 적용함. 이 파일은 기록용.
-- 표 권한(grant)은 그대로 두고 revoke는 하지 않음. 접근 제한은 아래 RLS 정책이 맡음.

-- 1) 주인이 없는 기존 항목을 지움(로그인 기능 전에 누구나 넣은 항목)
delete from public.shop_items;

-- 2) 항목 주인 열: 새 항목은 DB가 로그인한 사용자의 id로 채움(트리거 없이 기본값으로)
alter table public.shop_items
  add column user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade;

-- 정책이 user_id로 걸러 내므로 색인을 둠
create index shop_items_user_id_idx on public.shop_items (user_id);

-- 3) 모두 허용 정책 4개를 지움
drop policy "shop_items 누구나 읽기" on public.shop_items;
drop policy "shop_items 누구나 추가" on public.shop_items;
drop policy "shop_items 누구나 수정" on public.shop_items;
drop policy "shop_items 누구나 삭제" on public.shop_items;

-- 4) 로그인한 사용자(authenticated)가 자기 항목만 보고, 넣고, 고치고, 지우게 함
--    auth.uid()를 (select ...)로 감싸면 행마다 다시 부르지 않고 한 번만 계산함(Supabase 권장 방식)
--    anon(로그인하지 않은 사용자)에게는 정책이 없으므로 아무 행도 보거나 바꿀 수 없음
create policy "shop_items 자기 항목 읽기" on public.shop_items
  for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "shop_items 자기 항목 추가" on public.shop_items
  for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "shop_items 자기 항목 수정" on public.shop_items
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "shop_items 자기 항목 삭제" on public.shop_items
  for delete to authenticated
  using ((select auth.uid()) = user_id);
