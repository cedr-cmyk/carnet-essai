-- V.1.10.128 (script 48) : chacun peut supprimer son propre compte depuis l'appli (demandé par Google Play et l'App Store)
-- • Archer, parent ou encadrant : le compte et ses accès disparaissent. Les fiches des archers restent dans le carnet de l'entraîneur
--   (la demande de suppression des données, script 32, reste là pour ça).
-- • Entraîneur : tout son carnet part avec (archers, séances, concours, documents…). L'appli appelle d'abord la fonction
--   « à blanc » (p_essai = vrai : vérifie sans rien supprimer), efface ses fichiers déposés, puis la rappelle avec le mot « SUPPRIMER ».
-- • Le compte administrateur ne peut jamais être supprimé de cette façon.
-- Chaque suppression est notée dans le journal de l'administrateur (sans aucune donnée du carnet).
-- N'ajoute qu'une fonction : ne change rien pour le carnet de tous les jours. Peut être relancé sans risque.
-- À lancer une fois dans Supabase › SQL Editor.

create or replace function public.supprimer_mon_compte(p_confirmation text default '', p_essai boolean default false)
returns text language plpgsql security definer set search_path = public, auth
as $$
declare
  moi uuid := auth.uid();
  e text;
  entraineur boolean;
  adm uuid;
begin
  if moi is null then raise exception 'connexion requise'; end if;
  if public.est_admin() then raise exception 'compte administrateur : il ne peut pas être supprimé depuis l''appli'; end if;
  select email into e from auth.users where id = moi;
  if e is null then raise exception 'compte introuvable'; end if;
  entraineur := exists (select 1 from coach where uid = moi);
  if entraineur and coalesce(p_confirmation, '') <> 'SUPPRIMER' then
    raise exception 'pour un entraîneur, écris SUPPRIMER pour confirmer';
  end if;
  if p_essai then return case when entraineur then 'entraineur' else 'compte' end; end if; -- vérification seule
  -- le journal est rangé au nom de l'administrateur : il reste quand le compte part
  select uid into adm from coach where admin is true order by cree_le limit 1;
  if adm is not null then
    insert into admin_journal (admin, action, cible)
    values (adm, case when entraineur then 'compte entraîneur supprimé par son titulaire' else 'compte supprimé par son titulaire' end, e);
  end if;
  delete from auth.users where id = moi; -- ses accès, ses liens et (pour un entraîneur) tout son carnet partent avec
  return case when entraineur then 'entraineur' else 'compte' end;
end $$;

revoke all on function public.supprimer_mon_compte(text, boolean) from public, anon;
grant execute on function public.supprimer_mon_compte(text, boolean) to authenticated;
