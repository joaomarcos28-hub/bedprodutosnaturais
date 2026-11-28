---
name: usabilidade
description: Avaliação heurística, testes de usabilidade, métricas de UX e redução de fricção para interfaces mais intuitivas.
---

# Usability

> An interface that needs a manual has failed its usability test.

## Scope
Use this skill when conducting usability evaluations, planning user testing, measuring UX metrics, reducing friction in flows, or auditing existing interfaces against usability heuristics.

## Principles
1. Users Don''t Read -- They Scan: Design for scanning, not reading
2. Cognitive Load Is the Enemy: Every decision costs mental energy
3. Errors Are Design Failures: If users make errors, we failed, not them
4. Consistency Reduces Learning Curve
5. Feedback Must Be Immediate: Users need to know their actions worked

## Rules

### Nielsen''s 10 Heuristics (Mandatory Checks)
1. Visibility of system status (progress, loading, success states)
2. Match between system and real world (use user language, not tech terms)
3. User control and freedom (undo, cancel, back)
4. Consistency and standards (same actions = same results everywhere)
5. Error prevention (guard rails before errors happen)
6. Recognition rather than recall (show options, don''t make users remember)
7. Flexibility and efficiency (shortcuts for expert users)
8. Aesthetic and minimalist design (remove clutter)
9. Help users recover from errors (clear error messages with solutions)
10. Help and documentation (searchable, task-focused)

### Cognitive Load Reduction
- DO: Progressive disclosure: show only what''s needed at each step
- DO: Default values for common choices
- DO: Chunking: group related items (Miller''s Law: 7±2)
- DON''T: Show all options at once if only 1-2 are commonly used

### Forms & Input
- DO: Input field labels above the field (not inside)
- DO: Show errors inline, immediately after validation
- DO: Auto-format inputs (phone: +1 (555) 555-5555)
- DON''T: Clear form on error -- preserve valid inputs

### Feedback & System Status
- DO: Response time < 100ms feels instant
- DO: 100ms-1s: show no loader (brief)
- DO: 1-10s: show progress bar
- DO: 10s+: show detailed progress with time estimate
- DON''T: Silently fail -- always acknowledge user actions

## UX Metrics
- Task Completion Rate: % of users completing core tasks
- Time on Task: Time to complete a standard task
- Error Rate: Errors per task attempt
- SUS Score: System Usability Scale (68 = average, 85+ = excellent)

## Checklist
- [ ] All 10 Nielsen heuristics checked
- [ ] Loading/success/error states for all interactions
- [ ] No form clears on error
- [ ] Error messages are actionable
- [ ] Critical tasks under 3 clicks
- [ ] User testing with 5+ participants completed
