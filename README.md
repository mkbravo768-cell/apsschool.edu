# APS Oghi / PakSoft School Platform

## Pages
- `index.html`: APS Oghi public school website.
- `homework.html`: browser-local homework portal.
- `learning.html`: free static learning activities: small English/Urdu word list, vocabulary, addition quiz and general knowledge.
- `schools.html`: PakSoft School Platform information and WhatsApp enquiry preview.

## Current limitations
This is currently a static HTML/CSS/JavaScript project. Browser localStorage is device/browser-specific, not a shared school database. The school enquiry page prepares a WhatsApp message; it does not create an account. The small bilingual dictionary is not a full sentence translator. Do not use these pages for confidential student records or fee collection.

## Production SaaS work required before selling subscriptions
1. Backend API and managed database with strict tenant isolation.
2. Secure authentication, password reset and role-based permissions for platform owner, school admin, teacher, parent and student.
3. Server-side validation, rate limits, audit logs, backups, restore and data export.
4. School onboarding, subdomains/custom domains, branding and school-specific academic setup.
5. Shared homework, announcements, assignments, submissions and parent/student views.
6. Subscription plans, invoices, payment verification and grace-period rules; integrate payment providers only with approved merchant access.
7. Privacy notice, guardian consent, data retention/deletion, child-safety controls and security testing.
8. Full sentence translation through a vetted translation API or self-hosted model, with machine-translation labels and teacher review.
9. Automated tests, mobile/browser testing, deployment and monitoring.

## Safety
These static pages are learning/demo tools, not a production student information system. Never put administrator passwords or API secrets in browser JavaScript.
