-- Only for the original Akesis schema. No data changes.
begin;
revoke execute on function public.rls_auto_enable() from public,anon,authenticated;
revoke all on public.tasks,public.profiles,public.goals,public.objectives,public.habits,public.habit_logs,public.metrics,public.metric_logs,public.journal_entries,public.activities,public.daily_check_ins from anon;
revoke truncate,references,trigger on public.tasks,public.profiles,public.goals,public.objectives,public.habits,public.habit_logs,public.metrics,public.metric_logs,public.journal_entries,public.activities,public.daily_check_ins from authenticated;
commit;
