-- Recovered from the exact SQL statement recorded in the hosted Supabase migration ledger.
-- Original migration: 20261230193032 artworks_price_ceiling_under_300_myr
-- Do not edit this historical migration. Add a new migration for future changes.

ALTER TABLE public.artworks
      DROP CONSTRAINT IF EXISTS artworks_price_myr_check;
    ALTER TABLE public.artworks
      ADD CONSTRAINT artworks_price_myr_check
      CHECK (price_myr > 0 AND price_myr < 300);
