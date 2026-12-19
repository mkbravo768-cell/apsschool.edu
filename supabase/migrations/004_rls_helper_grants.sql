-- Allow anonymous website requests to evaluate the RLS helper predicates.
-- These SECURITY DEFINER functions return only booleans and use auth.uid();
-- anonymous callers therefore receive false for membership/owner checks.
-- Without EXECUTE for anon, public school/homework SELECT policies can error.

grant execute on function public.is_school_member(uuid) to anon, authenticated;
grant execute on function public.has_school_role(uuid,text[]) to anon, authenticated;
grant execute on function public.is_platform_admin() to anon, authenticated;
grant execute on function public.can_teach_homework(uuid,uuid,uuid) to authenticated;
