import { db } from "../firebase";

import {
  collection,
  addDoc,
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  onSnapshot,
  serverTimestamp,
  query,
  orderBy,
  writeBatch,
} from "firebase/firestore";

// Format Firestore timestamp for dashboard
const formatDate = (timestamp) => {
  if (!timestamp) return "Recently added";
  const date = timestamp.toDate ? timestamp.toDate() : new Date(timestamp);
  return date.toLocaleDateString("en-IN", {
    day: "2-digit",
    month: "short",
    year: "numeric",
  });
};

// Create an in-app notification for mobile app user/dealer
export const pushUserNotification = async ({
  userId,
  title,
  body,
  type = "system",
  referenceId = "",
}) => {
  if (!userId) return;
  await addDoc(collection(db, "notifications"), {
    userId,
    title,
    body,
    type,
    referenceId,
    read: false,
    createdAt: serverTimestamp(),
  });
};

// Check whether logged-in user is Admin via Firestore users/{uid}.role
export const checkAdminRole = async (uid) => {
  if (!uid) return false;
  try {
    const snap = await getDoc(doc(db, "users", uid));
    if (!snap.exists()) return false;
    return String(snap.data().role || "").toLowerCase() === "admin";
  } catch {
    return false;
  }
};

// Listen to orders in real time
export const subscribeToOrders = (callback, onError) => {
  const q = query(collection(db, "orders"), orderBy("createdAt", "desc"));

  return onSnapshot(
    q,
    (snapshot) => {
      const orders = snapshot.docs.map((item) => {
        const data = item.data();

        return {
          id: item.id,
          customer: data.customer || data.customerName || "Customer",
          customerId: data.customerId || "",
          customerEmail: data.customerEmail || "",
          customerPhone: data.customerPhone || "",
          product: data.product || data.productName || "Product",
          items: Array.isArray(data.items) ? data.items : [],
          amount: data.amount ?? data.total ?? 0,
          date: data.date || formatDate(data.createdAt),
          status: data.status || "Pending",
          orderType: data.orderType || "Customer",
          isBulkOrder: Boolean(data.isBulkOrder || data.orderType === "Dealer"),
          paymentId: data.paymentId || "",
          paymentMethod: data.paymentMethod || "Razorpay Test",
          address: data.deliveryAddress || data.address || "",
          lat: data.lat ?? null,
          lng: data.lng ?? null,
        };
      });

      callback(orders);
    },
    onError,
  );
};

// Update order status & notify customer/dealer in real time
export const updateOrderStatus = async (id, status, orderInfo = {}) => {
  await updateDoc(doc(db, "orders", id), {
    status,
    updatedAt: serverTimestamp(),
  });

  if (orderInfo?.customerId) {
    await pushUserNotification({
      userId: orderInfo.customerId,
      title: `Order ${status}`,
      body: `Order ${id.slice(0, 8)} (${orderInfo.product || "AquaCare"}) is now ${status}.`,
      type: "order",
      referenceId: id,
    }).catch(console.error);
  }
};

// Listen to service requests
export const subscribeToServiceRequests = (callback, onError) => {
  const q = query(
    collection(db, "service_requests"),
    orderBy("createdAt", "desc"),
  );

  return onSnapshot(
    q,
    (snapshot) => {
      const requests = snapshot.docs.map((item) => {
        const data = item.data();

        return {
          id: item.id,
          customer: data.customer || data.customerName || "Customer",
          customerId: data.customerId || "",
          phone: data.phone || "",
          address: data.address || "",
          service: data.service || data.issue || "Service Request",
          productName: data.productName || "",
          preferredDate: data.preferredDate || data.date || formatDate(data.createdAt),
          date: data.date || formatDate(data.createdAt),
          status: data.status || "Pending",
          technician: data.technician || "",
          notes: data.notes || "",
        };
      });

      callback(requests);
    },
    onError,
  );
};

// Update service status & notify customer
export const updateServiceStatus = async (
  id,
  status,
  serviceInfo = {},
  technician = "",
) => {
  const payload = {
    status,
    updatedAt: serverTimestamp(),
  };
  if (technician) {
    payload.technician = technician;
  }

  await updateDoc(doc(db, "service_requests", id), payload);

  if (serviceInfo?.customerId) {
    await pushUserNotification({
      userId: serviceInfo.customerId,
      title: `Service Request ${status}`,
      body: `${serviceInfo.service || "RO Service"} status updated to ${status}${technician ? ` (Tech: ${technician})` : ""}.`,
      type: "service",
      referenceId: id,
    }).catch(console.error);
  }
};

// Listen to dealers
export const subscribeToDealers = (callback, onError) => {
  return onSnapshot(
    collection(db, "dealers"),
    (snapshot) => {
      callback(
        snapshot.docs.map((item) => ({
          id: item.id,
          ...item.data(),
        })),
      );
    },
    onError,
  );
};

// Approve or reject dealer across dealers/{id}, users/{id}, and notifications
export const updateDealerStatus = async (id, status, dealerInfo = {}) => {
  await updateDoc(doc(db, "dealers", id), {
    status,
    updatedAt: serverTimestamp(),
  });

  await setDoc(
    doc(db, "users", id),
    {
      role: "Dealer",
      dealerStatus: status,
      updatedAt: serverTimestamp(),
    },
    { merge: true },
  );

  await pushUserNotification({
    userId: id,
    title: `Dealer Account ${status}`,
    body:
      status === "Approved"
        ? `Congratulations ${dealerInfo?.businessName || dealerInfo?.name || "Partner"}! Your wholesale dealer account is now active.`
        : `Your dealer application status was updated to ${status}.`,
    type: "dealer",
    referenceId: id,
  }).catch(console.error);
};

// Listen to products
export const subscribeToProducts = (callback, onError) => {
  return onSnapshot(
    collection(db, "products"),
    (snapshot) => {
      const list = snapshot.docs.map((item) => ({
        id: item.id,
        ...item.data(),
      }));
      list.sort((a, b) => (a.name || "").localeCompare(b.name || ""));
      callback(list);
    },
    onError,
  );
};

// Add product
export const addProduct = async (product) => {
  return await addDoc(collection(db, "products"), {
    ...product,
    createdAt: serverTimestamp(),
  });
};

// Update product
export const updateProduct = async (id, product) => {
  await updateDoc(doc(db, "products", id), {
    ...product,
    updatedAt: serverTimestamp(),
  });
};

// Delete product
export const deleteProduct = async (id) => {
  await deleteDoc(doc(db, "products", id));
};

// Seed 52 AquaCare products idempotently to Firestore
export const seedProductsCatalog = async (items) => {
  const batch = writeBatch(db);
  for (const item of items) {
    const ref = doc(db, "products", item.id);
    batch.set(
      ref,
      {
        name: item.name,
        category: item.category,
        price: Number(item.price),
        wholesalePrice: Number(item.wholesalePrice),
        stock: Number(item.stock ?? 50),
        description: item.description || "",
        imageKey: item.imageKey || "purifier_ro_uv",
        imageUrl: item.imageUrl || "",
        updatedAt: serverTimestamp(),
      },
      { merge: true },
    );
  }
  await batch.commit();
};
