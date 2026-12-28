create table produk(id bigint generated always as identity primary key, n text not null, k text not null, h int not null check(h>0), s int not null default 0 check(s>=0), d text default '', i text default '', urut int default 0);
create table toko(id int primary key default 1 check(id=1), toko text, wa text default '');
create table pesanan(no text primary key, t timestamptz default now(), nama text, hp text, alamat text, items jsonb, total int, status text default 'menunggu', url text);
create table admin(uid uuid primary key references auth.users);

alter table produk enable row level security;
alter table toko enable row level security;
alter table pesanan enable row level security;
alter table admin enable row level security;

create function is_admin() returns boolean language sql security definer set search_path='' as
$$ select exists(select 1 from public.admin where uid=auth.uid()) $$;

create policy baca_produk on produk for select using(true);
create policy admin_produk on produk for all to authenticated using(is_admin()) with check(is_admin());
create policy baca_toko on toko for select using(true);
create policy admin_toko on toko for update to authenticated using(is_admin());
create policy admin_pesanan on pesanan for select to authenticated using(is_admin());

grant select on produk, toko to anon, authenticated;
grant insert, update, delete on produk to authenticated;
grant update on toko to authenticated;
grant select on pesanan to authenticated;
grant all on produk, toko, pesanan to service_role;

-- pembeli membuka invoice lewat nomor acak miliknya
create function invoice(p_no text) returns setof pesanan language sql security definer set search_path='' as
$$ select * from public.pesanan where no=p_no $$;

grant execute on function is_admin(), invoice(text) to anon, authenticated;

-- tandai lunas dan kurangi stok, hanya sekali
create function lunas(p_no text) returns void language plpgsql security definer set search_path='' as $$
declare r jsonb;
begin
  update public.pesanan set status='lunas' where no=p_no and status<>'lunas' returning items into r;
  update public.produk p set s=greatest(0,p.s-(x->>'q')::int)
    from jsonb_array_elements(r) x where p.id=(x->>'id')::bigint;
end $$;
revoke execute on function lunas(text) from public, anon, authenticated;
grant execute on function lunas(text) to service_role;

insert into toko(toko) values('KANDANG ORCHID');
insert into produk(n,k,h,s,d) values
('Anggrek Bulan','Tanaman',85000,20,'Bunga tahan lama'),
('Dendrobium','Tanaman',55000,20,'Cocok untuk pemula'),
('Pupuk Anggrek','Obat Tanaman',28000,20,'Nutrisi daun dan bunga'),
('Fungisida 100 ml','Obat Tanaman',32000,20,'Untuk busuk akar dan bercak daun');
insert into admin values ('330e0c21-116c-4e7d-97e4-ba3e31633032');
INSERT INTO public.admin (id)
VALUES ('330e0c21-116c-4e7d-97e4-ba3e31633032');
INSERT INTO public.admin (uid)
SELECT id
FROM auth.users
WHERE email = 'orchid666@gmail.com'
ON CONFLICT (uid) DO NOTHING;
