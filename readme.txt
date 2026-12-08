========================================================
Restaurant Ordering System
Ryan Koh Kang Jun
========================================================

OVERVIEW
--------
A Node.js (Express) + PostgreSQL restaurant ordering application
following an MVC structure. This submission adds three features to
the provided starter application:

  1. Dining Feedback Management  - full CRUD, customer-owned
  2. Feedback Response Management - create / read / delete, nested replies
  3. Admin Management Dashboard   - order summary with filtering & sorting

All validation and access control is enforced at the database level
inside stored functions.


PREREQUISITES
-------------
  - Node.js (v18 or newer recommended)
  - PostgreSQL (v14 or newer)
  - pgAdmin (for restoring the database and running the SQL functions)


SETUP INSTRUCTIONS
------------------
1. Install dependencies
   From inside this project folder, run:
       npm install

2. Create the database
   In pgAdmin, create a new database named:
       restaurant_db

3. Restore the base schema and seed data
   Restore the provided starter dump into restaurant_db:
       database/restaurant_db_restore.sql
   This creates the 5 base tables (member, member_role, product,
   sale_order, sale_order_item) WITH seed data.
   (This is a PostgreSQL custom-format dump - restore it via
   pgAdmin: right-click restaurant_db > Restore..., or use pg_restore.)

4. Create the new tables and stored functions  (REQUIRED - do not skip)
   The starter dump above does NOT include the feedback/response
   tables or any functions. Open and run this file in pgAdmin's
   Query Tool against restaurant_db to add them:
       database/functions_&_stored_procedures.sql
   This creates the feedback and response tables plus all 9 functions:
       create_feedback, get_feedback, update_feedback, delete_feedback,
       get_product_feedback, create_response, get_response,
       delete_response, get_sale_order_summary

5. Configure environment variables
   Edit the .env file in this folder to match your local PostgreSQL:
       DB_HOST=localhost
       DB_USER=postgres
       DB_PASSWORD=<your postgres password>
       DB_NAME=restaurant_db
       DB_PORT=5432
       SESSION_SECRET=<any random string>
       PORT=3000
       NODE_ENV=development
   NOTE: DB_PASSWORD must match the password of your PostgreSQL
   'postgres' user, or the app will fail to connect.

6. Run the application
   Development (auto-restart):
       npm run dev
   Production:
       npm start
   Then open:
       http://localhost:3000


TEST ACCOUNTS
-------------
The seed data includes both ADMIN and USER accounts.
  - Log in as a USER  to test feedback and responses.
  - Log in as an ADMIN to access the Management Dashboard
    at /dashboard (USER accounts are correctly denied access).


FEATURE NOTES
-------------
- Feedback can only be submitted for items in your own COMPLETED
  orders. Members can edit/delete only their own feedback.
- Responses: a member cannot post a top-level response to their own
  feedback, but may post nested replies within the thread. Members
  can delete only their own responses (child replies cascade).
- Dashboard: get_sale_order_summary joins member, sale_order,
  sale_order_item and product, and supports date-range, product
  category, sort column and sort direction filters in combination,
  all computed at the database level.


PROJECT STRUCTURE
-----------------
  config/       - database connection pool
  controllers/  - request handlers (feedback, response, dashboard, auth)
  database/     - DB restore file + functions_&_stored_procedures.sql
  middleware/   - authentication / admin access control
  models/       - DB access layer (calls the stored functions)
  public/       - static assets (css, client-side js)
  routes/       - Express routes (page routes + JSON API routes)
  views/        - HTML pages
  server.js     - application entry point

========================================================
CA2 ADDITIONS
========================================================

OVERVIEW
--------
This submission builds on the CA1 application above, adding three
further features required for CA2:

  1. Cart Management        - full CRUD, member-owned, Prisma ORM
  2. Checkout                - flexible, stacking discount system
  3. Transaction Management  - place_orders stored procedure

Prisma ORM was integrated for all new Cart/Checkout functionality,
alongside the existing raw pg query layer used by CA1 features.


PREREQUISITES (ADDITIONAL)
---------------------------
  - Prisma CLI (installed via npm install, see below)
  - A second database named "manufacturer", used only for the
    indexing task and not required by the application itself


SETUP INSTRUCTIONS (ADDITIONAL)
--------------------------------
1. Install dependencies (already covers Prisma)
       npm install

2. Add the DATABASE_URL variable to your .env file, alongside the
   existing DB_* variables:
       DATABASE_URL="postgresql://postgres:<your password>@localhost:5432/restaurant_db?schema=public"

3. Generate the Prisma client
       npx prisma generate

4. The cart, cart_item, and discount_rule tables are already part
   of database/restaurant_db_restore.sql if restoring fresh, or
   already exist if continuing from the CA1 database above.

5. Seed at least one discount_rule row of each type (PRODUCT_QTY,
   CART_VALUE, DELIVERY_TIER) if testing checkout on a fresh
   database, since none are seeded by default.

6. The place_orders stored procedure is included in
       database/functions_&_stored_procedures.sql
   alongside the CA1 feedback/response functions. Run this file in
   pgAdmin's Query Tool against restaurant_db if setting up fresh.


FEATURE NOTES (ADDITIONAL)
----------------------------
- Cart: each member has exactly one cart. Adding a product already
  in the cart increases its quantity rather than creating a
  duplicate row.
- Checkout: discount rules are stored as data in the discount_rule
  table rather than hardcoded, allowing product quantity discounts,
  cart value discounts, and tiered delivery fees to stack and to be
  extended by inserting new rows, with no code changes required.
- Transaction Management: place_orders processes a cart item by
  item. Available items are converted into a sale order and removed
  from the cart; unavailable items are skipped and left in the
  cart. Previously processed items remain committed even if a later
  item in the same cart is unavailable.


PROJECT STRUCTURE (ADDITIONAL)
---------------------------------
  prisma/           - Prisma schema, migrations
  generated/        - generated Prisma client
  models/Cart.js       - cart model functions
  models/Checkout.js   - checkout and place_orders model functions
  controllers/cartController.js
  controllers/checkoutController.js
  routes/cart.js
  routes/checkout.js
  views/cart/       - add to cart / retrieve cart pages
  views/checkout.html