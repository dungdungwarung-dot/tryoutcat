-- Jalankan sekali di Supabase: SQL Editor -> New query -> Run
create extension if not exists pgcrypto with schema extensions;

create table admin(username text primary key, sandi text not null, token text, sampai timestamptz, gagal int not null default 0, kunci timestamptz);
create table peserta(nomor text primary key, nama text not null, sandi text not null, aktif boolean not null default true,
  berlaku_sampai date, token text, sampai timestamptz, gagal int not null default 0, kunci timestamptz, dibuat timestamptz default now());
create table bank_soal(id int primary key check(id=1), data jsonb not null);
create table hasil(id bigint generated always as identity primary key, nomor text references peserta on delete cascade,
  paket text, nilai jsonb, total int, lulus boolean, waktu timestamptz default now());

-- Semua tabel tertutup; akses hanya lewat fungsi di bawah
alter table admin enable row level security;
alter table peserta enable row level security;
alter table bank_soal enable row level security;
alter table hasil enable row level security;

create function login_peserta(p_nomor text, p_sandi text) returns jsonb language plpgsql security definer set search_path=public,extensions as $$
declare r peserta; t text;
begin
  select * into r from peserta where nomor=trim(p_nomor) for update;
  if not found then return '{"error":"Nomor peserta atau kata sandi salah."}'; end if;
  if r.kunci>now() then return '{"error":"Terlalu banyak percobaan. Coba lagi 15 menit."}'; end if;
  if r.sandi<>crypt(p_sandi,r.sandi) then
    update peserta set gagal=case when gagal>=4 then 0 else gagal+1 end, kunci=case when gagal>=4 then now()+interval '15 minutes' end where nomor=r.nomor;
    return '{"error":"Nomor peserta atau kata sandi salah."}';
  end if;
  if not r.aktif or r.berlaku_sampai<(now() at time zone 'Asia/Jakarta')::date then return '{"error":"Akun tidak aktif. Hubungi admin."}'; end if;
  t:=encode(gen_random_bytes(24),'hex');
  update peserta set token=t, sampai=now()+interval '6 hours', gagal=0, kunci=null where nomor=r.nomor;
  return jsonb_build_object('token',t,'n',r.nama,'id',r.nomor);
end $$;

create function cek_peserta(p_token text) returns text language sql security definer set search_path=public as $$
  select nomor from peserta where token=p_token and sampai>now() and aktif
    and (berlaku_sampai is null or berlaku_sampai>=(now() at time zone 'Asia/Jakarta')::date) $$;

create function sesi_aktif(p_token text) returns boolean language sql security definer set search_path=public as $$
  select cek_peserta(p_token) is not null $$;

create function ambil_soal(p_token text) returns jsonb language sql security definer set search_path=public as $$
  select data from bank_soal where cek_peserta(p_token) is not null $$;

create function simpan_hasil(p_token text, p_paket text, p_nilai jsonb, p_total int, p_lulus boolean) returns void language sql security definer set search_path=public as $$
  insert into hasil(nomor,paket,nilai,total,lulus) select cek_peserta(p_token),p_paket,p_nilai,p_total,p_lulus where cek_peserta(p_token) is not null $$;

create function admin_login(p_user text, p_sandi text) returns jsonb language plpgsql security definer set search_path=public,extensions as $$
declare r admin; t text;
begin
  select * into r from admin where username=p_user for update;
  if not found or r.kunci>now() then return '{"error":"Login gagal."}'; end if;
  if r.sandi<>crypt(p_sandi,r.sandi) then
    update admin set gagal=case when gagal>=4 then 0 else gagal+1 end, kunci=case when gagal>=4 then now()+interval '15 minutes' end where username=p_user;
    return '{"error":"Login gagal."}';
  end if;
  t:=encode(gen_random_bytes(24),'hex');
  update admin set token=t, sampai=now()+interval '2 hours', gagal=0, kunci=null where username=p_user;
  return jsonb_build_object('token',t);
end $$;

create function cek_admin(p_token text) returns void language plpgsql security definer set search_path=public as $$
begin
  if not exists(select 1 from admin where token=p_token and sampai>now()) then raise exception 'Sesi admin berakhir. Muat ulang lalu login.'; end if;
end $$;

create function admin_data(p_token text) returns jsonb language plpgsql security definer set search_path=public as $$
begin
  perform cek_admin(p_token);
  return jsonb_build_object(
    'soal',coalesce((select jsonb_array_length(data) from bank_soal),0),
    'peserta',coalesce((select jsonb_agg(jsonb_build_object('nomor',nomor,'nama',nama,'aktif',aktif,'sampai',berlaku_sampai) order by dibuat,nomor) from peserta),'[]'),
    'hasil',coalesce((select jsonb_agg(x) from (select p.nomor,p.nama,h.paket,h.total,h.lulus,h.waktu from hasil h join peserta p using(nomor) order by h.waktu desc limit 100) x),'[]'));
end $$;

-- Tambah peserta baru, atau perbarui yang sudah ada (sandi kosong = tidak diubah)
create function admin_simpan(p_token text, p_nomor text, p_nama text, p_sandi text, p_aktif boolean, p_sampai date) returns void language plpgsql security definer set search_path=public,extensions as $$
begin
  perform cek_admin(p_token);
  if coalesce(trim(p_nomor),'')='' or coalesce(trim(p_nama),'')='' then raise exception 'Nomor dan nama wajib diisi.'; end if;
  if coalesce(p_sandi,'')<>'' and length(p_sandi)<6 then raise exception 'Kata sandi minimal 6 karakter.'; end if;
  if exists(select 1 from peserta where nomor=trim(p_nomor)) then
    update peserta set nama=trim(p_nama), aktif=p_aktif, berlaku_sampai=p_sampai, gagal=0, kunci=null,
      sandi=case when coalesce(p_sandi,'')='' then sandi else crypt(p_sandi,gen_salt('bf')) end,
      token=case when p_aktif and coalesce(p_sandi,'')='' then token end where nomor=trim(p_nomor);
  else
    if coalesce(p_sandi,'')='' then raise exception 'Peserta baru wajib punya kata sandi.'; end if;
    insert into peserta(nomor,nama,sandi,aktif,berlaku_sampai) values(trim(p_nomor),trim(p_nama),crypt(p_sandi,gen_salt('bf')),p_aktif,p_sampai);
  end if;
end $$;

create function admin_hapus(p_token text, p_nomor text) returns void language plpgsql security definer set search_path=public as $$
begin perform cek_admin(p_token); delete from peserta where nomor=p_nomor; end $$;

create function admin_unggah_soal(p_token text, p_data jsonb) returns void language plpgsql security definer set search_path=public as $$
begin
  perform cek_admin(p_token);
  insert into bank_soal values(1,p_data) on conflict(id) do update set data=excluded.data;
end $$;

revoke execute on function cek_peserta(text), cek_admin(text) from public, anon, authenticated;

-- GANTI kata sandi admin di bawah ini SEBELUM menekan Run
insert into admin(username,sandi) values('admin', extensions.crypt('GantiSandiIni123', extensions.gen_salt('bf')));
