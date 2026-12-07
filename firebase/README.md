# AquaCare Firebase Configuration (Spark Free Plan)

## 1. Firestore Security Rules
Copy `firestore.rules` into **Firebase Console → Firestore Database → Rules** and click **Publish**.
- Admin UID `61wIx9oM4ug6NoT1Ylcvwr6ft8w2` (or any user with `role: "Admin"` in `users/{uid}`) has full admin privileges.
- Customers and Dealers can only read/create their own orders, service requests, and notifications.

## 2. Composite Indexes
`mobile_app` sorts `orders`, `service_requests`, and `notifications` client-side after filtering by `customerId` / `userId`, so it works out of the box without manual index setup. For larger scale, deploy `firestore.indexes.json` via:
```bash
firebase deploy --only firestore:rules,firestore:indexes
```

## 3. Initial Data Seed
Log into the React **Admin Panel**, go to **Products**, and click **Seed 52 Products** to populate all 52 AquaCare items (retail & wholesale pricing) in Firestore in one click.
