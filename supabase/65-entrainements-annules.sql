-- Script 65 (V.1.10.179) : entrainements annules dans l'espace archer, evenements du calendrier lisibles par les encadrants. A lancer apres le script 64.
do $x$
declare d text; n text;
begin
  -- 1. l'archer voit l'entrainement annule, avec la raison (l'ancienne version de l'appli l'affiche dans le theme)
  d := pg_get_functiondef('public.espace_archer(uuid, text)'::regprocedure);
  if position('''annule''' in d) = 0 then
    n := replace(d, '''theme'', s.data->>''theme'', ''lieu'', s.data->>''lieu'', ''clubId'', s.data->>''clubId'', ''public'', s.data->>''public'',',
      '''theme'', case when jsonb_typeof(s.data->''annule'') = ''object'' then trim(both '' :'' from ''ANNULÉ : '' || coalesce(s.data->''annule''->>''raison'', '''')) else s.data->>''theme'' end, ''lieu'', s.data->>''lieu'', ''clubId'', s.data->>''clubId'', ''public'', s.data->>''public'', ''annule'', case when jsonb_typeof(s.data->''annule'') = ''object'' then jsonb_build_object(''raison'', coalesce(s.data->''annule''->>''raison'', '''')) end,');
    if n = d then raise exception 'espace_archer : texte introuvable'; end if;
    execute n;
  end if;
  -- 2. on ne repond plus a un entrainement annule
  d := pg_get_functiondef('public.archer_repondre(uuid, text, text, text)'::regprocedure);
  if position('''annule''' in d) = 0 then
    n := replace(d, 'if s is null or not seance_pour(s, ar)', 'if jsonb_typeof(s->''annule'') = ''object'' then raise exception ''entrainement annule''; end if;
  if s is null or not seance_pour(s, ar)');
    if n = d then raise exception 'archer_repondre : texte introuvable'; end if;
    execute n;
  end if;
  -- 3. encadrants : evenements de leurs clubs, en lecture seulement
  d := pg_get_functiondef('public.enc_peut(uuid, text, text, jsonb, boolean)'::regprocedure);
  if position('''evenements''' in d) = 0 then
    n := replace(d, 'elsif p_col in (''dossiers'', ''fiches'') then return not p_ecrire;', 'elsif p_col in (''dossiers'', ''fiches'') then return not p_ecrire;
  elsif p_col = ''evenements'' then return not p_ecrire and voir_s and (coalesce(p_data->>''clubId'', '''') = '''' or cl ? (p_data->>''clubId''));');
    if n = d then raise exception 'enc_peut : texte introuvable'; end if;
    execute n;
  end if;
end $x$;
