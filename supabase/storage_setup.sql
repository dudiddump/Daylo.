-- New, private bucket. Direct client access is intentionally not granted.
-- The deployed authenticated Edge Function is the only photo access path.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('daylo-private-photos', 'daylo-private-photos', false, 2097152, array['application/octet-stream'])
on conflict (id) do nothing;
