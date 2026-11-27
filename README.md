# Juba ServeLink
### Find. Connect. Get Things Done.

![Project Status](https://img.shields.io/badge/Status-In%20Development-orange)
![Platform](https://img.shields.io/badge/Platform-Web-blue)
![Frontend](https://img.shields.io/badge/Frontend-HTML%2FCSS%2FJavaScript-green)
![Database](https://img.shields.io/badge/Database-Supabase-3ECF8E)

## About the Project

Juba ServeLink is a digital service connection platform designed
to connect customers with skilled and reliable local service
providers in Juba, South Sudan.

The platform aims to make it easier for residents to find
professionals, request services, compare available providers
and communicate directly with service professionals.

Our goal is to build a convenient, accessible and trusted
digital platform that supports local businesses, skilled workers
and customers.

[![Global Ranking](https://stardev.io/developers/garango123/badge/languages/global.svg)](https://stardev.io/developers/garango123)


[![Country Ranking](https://stardev.io/developers/garango123/badge/languages/country.svg)](https://stardev.io/developers/garango123)



## Vision

To become a trusted digital platform connecting customers
and skilled professionals across South Sudan.

## Mission

To make local services more accessible by connecting people
who need services with professionals who can provide them.

## Main Service Categories

Juba ServeLink initially focuses on:

- Electrical services
- Plumbing
- Automotive and mechanical services
- Construction and masonry
- Painting and carpentry
- Cleaning services
- Delivery and moving
- Technology and computer repair
- Appliance repair
- Creative services
- Other local services

## Geographical Coverage

The initial service coverage includes:

1. Munuki
2. Gudele
3. Jebel
4. Kator
5. Tongpiny
6. Hai Cinema
7. Custom
8. Atlabara
9. Shirkat
10. Mauna
11. Kuwait

Additional neighbourhoods will be added as the platform expands.

## Current Features

- Responsive homepage for mobile and desktop.
- Service category navigation.
- Provider registration interface.
- Provider account creation using Supabase Authentication.
- Provider profile database.
- Provider application status management.
- Customer service request form connected to Supabase.
- Provider signup trigger that creates pending provider records, including when email confirmation is enabled.
- Database schema with Row Level Security policies.
- Supabase database integration.

## Technology Stack

**Frontend**
- HTML5
- CSS3
- JavaScript

**Backend and Database**
- Supabase
- PostgreSQL
- Supabase Authentication
- Row Level Security (RLS)

**Deployment**
- GitHub
- GitHub Pages

## How It Works

### For Customers

1. Visit Juba ServeLink.
2. Select the service required.
3. Enter your neighbourhood.
4. Describe the service you need.
5. Submit a service request.
6. Receive follow-up when provider matching becomes available.

### For Service Providers

1. Visit Juba ServeLink.
2. Open the provider registration page.
3. Create an account.
4. Enter professional and contact information.
5. Select service categories and neighbourhoods.
6. Submit an application for administrator review.

## Project Structure

```text
Juba-ServeLink/
│
├── index.html
├── provider-register.html
├── customer-request.html
├── supabase-schema.sql
└── README.md


https://stardev.io/developers/garango123


## Supabase setup

1. Open the Supabase project linked in the frontend.
2. Open SQL Editor and run the complete contents of `supabase-schema.sql`.
3. Configure email confirmation and the production redirect URL in Authentication settings.
4. Test provider registration with an email address you control, then confirm the account.
5. Review provider details before manually changing status to `approved`.
6. Submit a customer request and verify it appears in the `service_requests` table.

The frontend uses only the Supabase publishable key. Never put a service-role key in browser code. Public visitors cannot read customer requests or pending provider records.


## Administrator dashboard

Open the deployed website's admin.html page. The dashboard provides seven areas:
1. Provider application review with approve/reject decisions.
2. Registered provider management, including suspension and reinstatement.
3. Customer service request review and progress-status updates.
4. Overview metrics for providers, pending applications and service requests.
5. Service category management.
6. Juba neighbourhood management.
7. Administrator activity log.

### Enable the first administrator

1. Run the complete updated supabase-schema.sql in the Supabase SQL Editor.
2. In Supabase Authentication, create the first administrator account using an email address and a strong password.
3. In Supabase SQL Editor, grant the account administrator access. Replace the example email with the exact Auth email:

    insert into public.admin_users (user_id, email)
    select id, email from auth.users
    where lower(email) = lower('YOUR_ADMIN_EMAIL')
    on conflict (user_id) do nothing;

4. Open admin.html on the deployed website and sign in with that account.
5. To add another administrator, create their Auth account first, then explicitly grant access using the same SQL pattern.

The dashboard checks administrator membership in the database. Public visitors cannot read customer requests, pending provider records or administrator activity. Provider approval and status changes are restricted to administrators. Never put a Supabase service-role key in frontend code.
