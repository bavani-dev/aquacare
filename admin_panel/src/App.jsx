import { useEffect, useMemo, useState } from "react";
import "./App.css";
import AdminGate from "./AdminGate";
import { AQUACARE_CATALOG_SEED } from "./data/catalogSeed";

import {
  addProduct,
  deleteProduct,
  seedProductsCatalog,
  subscribeToDealers,
  subscribeToOrders,
  subscribeToProducts,
  subscribeToServiceRequests,
  updateDealerStatus,
  updateOrderStatus,
  updateProduct,
  updateServiceStatus,
} from "./services/databaseService";

const menu = [
  ["Overview", "▦"],
  ["Orders", "▤"],
  ["Products", "◈"],
  ["Dealers", "♙"],
  ["Service Desk", "⚙"],
];

const CATEGORIES = [
  "Purifiers",
  "Dispensers",
  "Pumps",
  "Filters",
  "Spare Parts",
  "Accessories",
];

const emptyProductForm = {
  name: "",
  category: "Purifiers",
  price: "",
  wholesalePrice: "",
  stock: "25",
  imageUrl: "",
  description: "",
};

const TODAY_LABEL = new Date().toLocaleDateString("en-IN", {
  day: "2-digit",
  month: "long",
  year: "numeric",
});

function AdminDashboard({ adminUser, onLogout }) {
  const [active, setActive] = useState("Overview");

  const [orders, setOrders] = useState([]);
  const [dealers, setDealers] = useState([]);
  const [servicesList, setServicesList] = useState([]);
  const [products, setProducts] = useState([]);

  const [loading, setLoading] = useState(true);
  const [dataError, setDataError] = useState("");
  const [actionError, setActionError] = useState("");
  const [toast, setToast] = useState("");
  const [updatingId, setUpdatingId] = useState(null);

  // Filters & search
  const [orderSearch, setOrderSearch] = useState("");
  const [orderStatusFilter, setOrderStatusFilter] = useState("All");
  const [orderTypeFilter, setOrderTypeFilter] = useState("All");

  const [productSearch, setProductSearch] = useState("");
  const [productCategoryFilter, setProductCategoryFilter] = useState("All");

  // Product modal
  const [productModalOpen, setProductModalOpen] = useState(false);
  const [editingProductId, setEditingProductId] = useState(null);
  const [productForm, setProductForm] = useState(emptyProductForm);
  const [seeding, setSeeding] = useState(false);

  // Service technician assignment
  const [techInputs, setTechInputs] = useState({});

  const showToast = (msg) => {
    setToast(msg);
    setTimeout(() => setToast(""), 3500);
  };

  useEffect(() => {
    let activeSubscriptions = 0;
    let receivedSubscriptions = 0;

    const handleData = (setter) => (data) => {
      setter(data || []);
      receivedSubscriptions += 1;
      if (receivedSubscriptions >= activeSubscriptions) {
        setLoading(false);
      }
    };

    const handleError = (error) => {
      console.error("Firestore error:", error);
      setDataError(error?.message || "Unable to load data from Firebase.");
      setLoading(false);
    };

    const subscriptions = [];
    const subscribe = (callback) => {
      activeSubscriptions += 1;
      const unsubscribe = callback();
      if (typeof unsubscribe === "function") {
        subscriptions.push(unsubscribe);
      }
    };

    try {
      subscribe(() => subscribeToOrders(handleData(setOrders), handleError));
      subscribe(() => subscribeToDealers(handleData(setDealers), handleError));
      subscribe(() =>
        subscribeToServiceRequests(handleData(setServicesList), handleError),
      );
      subscribe(() => subscribeToProducts(handleData(setProducts), handleError));
    } catch (error) {
      handleError(error);
    }

    return () => {
      subscriptions.forEach((unsubscribe) => unsubscribe());
    };
  }, []);

  const updateOrder = async (order, status) => {
    setActionError("");
    setUpdatingId(order.id);
    try {
      await updateOrderStatus(order.id, status, order);
      showToast(`Order ${order.id.slice(0, 8)} marked as ${status}`);
    } catch (error) {
      console.error("Order update failed:", error);
      setActionError(error?.message || "Could not update order status.");
    } finally {
      setUpdatingId(null);
    }
  };

  const decideDealer = async (dealer, decision) => {
    setActionError("");
    setUpdatingId(dealer.id);
    try {
      await updateDealerStatus(dealer.id, decision, dealer);
      showToast(`Dealer ${dealer.businessName || dealer.name} ${decision}`);
    } catch (error) {
      console.error("Dealer update failed:", error);
      setActionError(error?.message || "Could not update dealer status.");
    } finally {
      setUpdatingId(null);
    }
  };

  const updateService = async (service, nextStatus) => {
    setActionError("");
    setUpdatingId(service.id);
    try {
      const tech = techInputs[service.id] ?? service.technician ?? "";
      await updateServiceStatus(service.id, nextStatus, service, tech.trim());
      showToast(`Service request updated to ${nextStatus}`);
    } catch (error) {
      console.error("Service update failed:", error);
      setActionError(error?.message || "Could not update service request.");
    } finally {
      setUpdatingId(null);
    }
  };

  const handleSeedProducts = async () => {
    setActionError("");
    setSeeding(true);
    try {
      await seedProductsCatalog(AQUACARE_CATALOG_SEED);
      showToast(`Seeded ${AQUACARE_CATALOG_SEED.length} AquaCare products to Firestore!`);
    } catch (error) {
      console.error("Seed failed:", error);
      setActionError(error?.message || "Could not seed catalog.");
    } finally {
      setSeeding(false);
    }
  };

  const openAddProduct = () => {
    setEditingProductId(null);
    setProductForm(emptyProductForm);
    setProductModalOpen(true);
  };

  const openEditProduct = (product) => {
    setEditingProductId(product.id);
    setProductForm({
      name: product.name || "",
      category: product.category || "Purifiers",
      price: String(product.price ?? ""),
      wholesalePrice: String(
        product.wholesalePrice ?? Math.round(Number(product.price || 0) * 0.75),
      ),
      stock: String(product.stock ?? 25),
      imageUrl: product.imageUrl || "",
      description: product.description || "",
    });
    setProductModalOpen(true);
  };

  const handleSaveProduct = async (e) => {
    e.preventDefault();
    setActionError("");
    const payload = {
      name: productForm.name.trim(),
      category: productForm.category,
      price: Number(productForm.price || 0),
      wholesalePrice: Number(
        productForm.wholesalePrice || Math.round(Number(productForm.price || 0) * 0.75),
      ),
      stock: Number(productForm.stock || 0),
      imageUrl: productForm.imageUrl.trim(),
      description: productForm.description.trim(),
      imageKey: "purifier_ro_uv",
    };

    if (!payload.name || payload.price <= 0) {
      setActionError("Product name and valid price are required.");
      return;
    }

    setUpdatingId(editingProductId || "new-product");
    try {
      if (editingProductId) {
        await updateProduct(editingProductId, payload);
        showToast("Product updated in Firestore");
      } else {
        await addProduct(payload);
        showToast("New product added to Firestore");
      }
      setProductModalOpen(false);
      setEditingProductId(null);
      setProductForm(emptyProductForm);
    } catch (error) {
      console.error("Save product failed:", error);
      setActionError(error?.message || "Could not save product.");
    } finally {
      setUpdatingId(null);
    }
  };

  const handleDeleteProduct = async (product) => {
    setActionError("");
    setUpdatingId(product.id);
    try {
      await deleteProduct(product.id);
      showToast(`Deleted "${product.name}"`);
    } catch (error) {
      console.error("Delete product failed:", error);
      setActionError(error?.message || "Could not delete product.");
    } finally {
      setUpdatingId(null);
    }
  };

  const money = (amount) =>
    "₹" + Number(amount || 0).toLocaleString("en-IN");

  const filteredOrders = useMemo(() => {
    return orders.filter((order) => {
      const matchesStatus =
        orderStatusFilter === "All" || order.status === orderStatusFilter;
      const matchesType =
        orderTypeFilter === "All" ||
        (orderTypeFilter === "Dealer" ? order.isBulkOrder : !order.isBulkOrder);
      const q = orderSearch.trim().toLowerCase();
      const matchesQuery =
        !q ||
        order.id.toLowerCase().includes(q) ||
        order.customer.toLowerCase().includes(q) ||
        order.product.toLowerCase().includes(q);
      return matchesStatus && matchesType && matchesQuery;
    });
  }, [orders, orderSearch, orderStatusFilter, orderTypeFilter]);

  const filteredProducts = useMemo(() => {
    return products.filter((p) => {
      const matchesCategory =
        productCategoryFilter === "All" || p.category === productCategoryFilter;
      const q = productSearch.trim().toLowerCase();
      const matchesQuery =
        !q ||
        (p.name || "").toLowerCase().includes(q) ||
        (p.category || "").toLowerCase().includes(q);
      return matchesCategory && matchesQuery;
    });
  }, [products, productSearch, productCategoryFilter]);

  const totalRevenue = orders
    .filter((o) => o.status !== "Cancelled")
    .reduce((sum, order) => sum + Number(order.amount || 0), 0);

  const pendingDealersCount = dealers.filter(
    (d) => (d.status || "Pending") === "Pending",
  ).length;

  const pendingOrdersCount = orders.filter(
    (order) => order.status === "Pending",
  ).length;

  const pendingServicesCount = servicesList.filter(
    (s) => (s.status || "Pending") === "Pending",
  ).length;

  const stats = [
    {
      label: "Total Revenue",
      value: money(totalRevenue),
      change: `${orders.length} total orders`,
      icon: "₹",
      color: "blue",
    },
    {
      label: "Pending Orders",
      value: pendingOrdersCount,
      change: "Live Firestore sync",
      icon: "▤",
      color: "purple",
    },
    {
      label: "Dealer Approvals",
      value: pendingDealersCount,
      change: `${dealers.length} total dealers`,
      icon: "♙",
      color: "green",
    },
    {
      label: "Service Tickets",
      value: pendingServicesCount,
      change: `${servicesList.length} total requests`,
      icon: "⚙",
      color: "orange",
    },
  ];

  return (
    <div className="app-shell">
      <aside className="sidebar">
        <div className="brand">
          <div className="brand-icon">A</div>
          <div>
            <h2>AquaCare</h2>
            <span>ADMIN CONSOLE</span>
          </div>
        </div>

        <div className="menu-label">WORKSPACE</div>

        <nav>
          {menu.map(([name, icon]) => (
            <button
              key={name}
              className={`nav-item ${active === name ? "active" : ""}`}
              onClick={() => setActive(name)}
            >
              <span className="nav-icon">{icon}</span>
              {name}

              {name === "Dealers" && pendingDealersCount > 0 && (
                <span className="nav-count">{pendingDealersCount}</span>
              )}
              {name === "Orders" && pendingOrdersCount > 0 && (
                <span className="nav-count">{pendingOrdersCount}</span>
              )}
              {name === "Service Desk" && pendingServicesCount > 0 && (
                <span className="nav-count">{pendingServicesCount}</span>
              )}
            </button>
          ))}
        </nav>

        <div className="sidebar-bottom">
          <div className="admin-avatar">AC</div>
          <div className="admin-info">
            <strong>{adminUser?.email?.split("@")[0] || "Admin"}</strong>
            <span>Administrator</span>
          </div>
          <button
            className="logout-chip"
            onClick={onLogout}
            title="Sign out"
          >
            Exit
          </button>
        </div>
      </aside>

      <main className="main-area">
        <header className="topbar">
          <div>
            <div className="breadcrumb">AquaCare / {active}</div>
            <h1>{active}</h1>
          </div>

          <div className="top-actions">
            <div className="live-status">
              <span></span> Live Firebase Sync
            </div>
            <button className="btn-outline" onClick={onLogout}>
              Logout
            </button>
          </div>
        </header>

        <div className="page-content">
          {toast && <div className="toast-banner">{toast}</div>}

          {dataError && (
            <div className="error-message" role="alert">
              Firebase error: {dataError}
            </div>
          )}

          {actionError && (
            <div className="error-message" role="alert">
              {actionError}
            </div>
          )}

          {loading ? (
            <div className="empty-state">
              Loading AquaCare live data from Firebase Firestore...
            </div>
          ) : (
            <>
              {/* OVERVIEW */}
              {active === "Overview" && (
                <>
                  <div className="welcome-row">
                    <div>
                      <h2>Welcome back, Admin</h2>
                      <p>
                        Real-time store overview synced with AquaCare Mobile App & Firestore.
                      </p>
                    </div>
                    <span className="date-label">{TODAY_LABEL}</span>
                  </div>

                  <div className="stats-grid">
                    {stats.map((stat) => (
                      <div className="stat-card" key={stat.label}>
                        <div className="stat-top">
                          <span>{stat.label}</span>
                          <div className={`stat-icon ${stat.color}`}>
                            {stat.icon}
                          </div>
                        </div>
                        <h2>{stat.value}</h2>
                        <span className="stat-change">{stat.change}</span>
                      </div>
                    ))}
                  </div>

                  <div className="content-card">
                    <div className="card-heading">
                      <div>
                        <h3>Recent Orders (Live Stream)</h3>
                        <p>New orders from Customer & Dealer apps appear here automatically</p>
                      </div>
                      <button
                        className="text-button"
                        onClick={() => setActive("Orders")}
                      >
                        View all →
                      </button>
                    </div>

                    {orders.length > 0 ? (
                      <OrderTable
                        orders={orders.slice(0, 6)}
                        updateOrder={updateOrder}
                        money={money}
                        updatingId={updatingId}
                        onCopyId={(id) => {
                          navigator.clipboard?.writeText(id);
                          showToast(`Copied Order ID: ${id}`);
                        }}
                      />
                    ) : (
                      <div className="empty-state">
                        No orders found in Firestore yet. Place an order in the Mobile App to see live sync!
                      </div>
                    )}
                  </div>

                  <div className="bottom-grid">
                    <div className="content-card">
                      <h3>Dealer Applications</h3>
                      <p className="muted">
                        {pendingDealersCount} pending · {dealers.length} total
                      </p>

                      {dealers.slice(0, 3).map((dealer) => (
                        <div className="mini-row" key={dealer.id}>
                          <div className="mini-avatar">
                            {(dealer.businessName || dealer.name || "D")[0]}
                          </div>
                          <div className="mini-details">
                            <strong>{dealer.businessName || dealer.name || "Unnamed Dealer"}</strong>
                            <span>
                              {dealer.city || "India"} · {dealer.email || ""}
                            </span>
                          </div>
                          <span
                            className={`status ${(dealer.status || "Pending").toLowerCase()}`}
                          >
                            {dealer.status || "Pending"}
                          </span>
                        </div>
                      ))}

                      {dealers.length === 0 && (
                        <div className="empty-state">No dealer applications found.</div>
                      )}

                      <button
                        className="text-button"
                        onClick={() => setActive("Dealers")}
                      >
                        Manage dealers →
                      </button>
                    </div>

                    <div className="content-card">
                      <h3>Service Desk</h3>
                      <p className="muted">Recent installation & AMC requests</p>

                      {servicesList.slice(0, 3).map((service) => (
                        <div className="mini-row" key={service.id}>
                          <div className="mini-avatar">⚙</div>
                          <div className="mini-details">
                            <strong>{service.service}</strong>
                            <span>
                              {service.customer} · {service.preferredDate}
                            </span>
                          </div>
                          <span
                            className={`status ${(service.status || "Pending").toLowerCase().replace(/\s+/g, "-")}`}
                          >
                            {service.status || "Pending"}
                          </span>
                        </div>
                      ))}

                      {servicesList.length === 0 && (
                        <div className="empty-state">No service requests found.</div>
                      )}

                      <button
                        className="text-button"
                        onClick={() => setActive("Service Desk")}
                      >
                        Open service desk →
                      </button>
                    </div>
                  </div>
                </>
              )}

              {/* ORDERS */}
              {active === "Orders" && (
                <div className="content-card">
                  <div className="card-heading">
                    <div>
                      <h3>Order Management</h3>
                      <p>Real-time customer & dealer bulk orders from Firestore</p>
                    </div>
                    <span className="total-label">{filteredOrders.length} orders</span>
                  </div>

                  <div className="toolbar">
                    <input
                      className="search-input"
                      placeholder="Search by Order ID, Customer, or Product..."
                      value={orderSearch}
                      onChange={(e) => setOrderSearch(e.target.value)}
                    />
                    <select
                      className="filter-select"
                      value={orderTypeFilter}
                      onChange={(e) => setOrderTypeFilter(e.target.value)}
                    >
                      <option value="All">All Roles</option>
                      <option value="Customer">Customer Orders</option>
                      <option value="Dealer">Dealer Bulk Orders</option>
                    </select>
                    <select
                      className="filter-select"
                      value={orderStatusFilter}
                      onChange={(e) => setOrderStatusFilter(e.target.value)}
                    >
                      <option value="All">All Statuses</option>
                      <option value="Pending">Pending</option>
                      <option value="Processing">Processing</option>
                      <option value="Shipped">Shipped</option>
                      <option value="Delivered">Delivered</option>
                      <option value="Cancelled">Cancelled</option>
                    </select>
                  </div>

                  {filteredOrders.length > 0 ? (
                    <OrderTable
                      orders={filteredOrders}
                      updateOrder={updateOrder}
                      money={money}
                      updatingId={updatingId}
                      onCopyId={(id) => {
                        navigator.clipboard?.writeText(id);
                        showToast(`Copied Order ID: ${id}`);
                      }}
                    />
                  ) : (
                    <div className="empty-state">
                      No matching orders found in Firestore.
                    </div>
                  )}
                </div>
              )}

              {/* DEALERS */}
              {active === "Dealers" && (
                <div className="content-card">
                  <div className="card-heading">
                    <div>
                      <h3>Dealer Applications</h3>
                      <p>
                        Approve wholesale dealer accounts — updates Firestore & unlocks mobile wholesale pricing instantly
                      </p>
                    </div>
                    <span className="total-label">{dealers.length} dealers</span>
                  </div>

                  {dealers.length === 0 ? (
                    <div className="empty-state">No dealer applications found.</div>
                  ) : (
                    <div className="table-wrap">
                      <table>
                        <thead>
                          <tr>
                            <th>Business / Dealer</th>
                            <th>Email & Phone</th>
                            <th>City & GST</th>
                            <th>Status</th>
                            <th>Action</th>
                          </tr>
                        </thead>
                        <tbody>
                          {dealers.map((dealer) => (
                            <tr key={dealer.id}>
                              <td>
                                <strong>{dealer.businessName || dealer.name || "Dealer"}</strong>
                                <div className="sub-cell">{dealer.name}</div>
                              </td>
                              <td>
                                <div>{dealer.email || "—"}</div>
                                <div className="sub-cell">{dealer.phone || ""}</div>
                              </td>
                              <td>
                                <div>{dealer.city || "—"}</div>
                                <div className="sub-cell">{dealer.gstNumber || "No GST"}</div>
                              </td>
                              <td>
                                <span
                                  className={`status ${(dealer.status || "Pending").toLowerCase()}`}
                                >
                                  {dealer.status || "Pending"}
                                </span>
                              </td>
                              <td className="actions">
                                <button
                                  className="approve-btn"
                                  disabled={updatingId === dealer.id || dealer.status === "Approved"}
                                  onClick={() => decideDealer(dealer, "Approved")}
                                >
                                  Approve
                                </button>
                                <button
                                  className="reject-btn"
                                  disabled={updatingId === dealer.id || dealer.status === "Rejected"}
                                  onClick={() => decideDealer(dealer, "Rejected")}
                                >
                                  Reject
                                </button>
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </div>
              )}

              {/* SERVICE DESK */}
              {active === "Service Desk" && (
                <div className="content-card">
                  <div className="card-heading">
                    <div>
                      <h3>Service Desk</h3>
                      <p>Manage RO installations, filter replacements, and AMC visits</p>
                    </div>
                    <span className="total-label">{servicesList.length} requests</span>
                  </div>

                  {servicesList.length === 0 ? (
                    <div className="empty-state">No service requests found.</div>
                  ) : (
                    <div className="table-wrap">
                      <table>
                        <thead>
                          <tr>
                            <th>Customer & Phone</th>
                            <th>Service & Product</th>
                            <th>Address & Date</th>
                            <th>Technician</th>
                            <th>Status</th>
                            <th>Actions</th>
                          </tr>
                        </thead>
                        <tbody>
                          {servicesList.map((service) => (
                            <tr key={service.id}>
                              <td>
                                <strong>{service.customer}</strong>
                                <div className="sub-cell">{service.phone || service.id.slice(0, 8)}</div>
                              </td>
                              <td>
                                <strong>{service.service}</strong>
                                <div className="sub-cell">{service.productName || "RO Unit"}</div>
                              </td>
                              <td>
                                <div>{service.preferredDate}</div>
                                <div className="sub-cell">{service.address || "—"}</div>
                              </td>
                              <td>
                                <input
                                  className="inline-input"
                                  placeholder="Assign tech"
                                  value={techInputs[service.id] ?? service.technician ?? ""}
                                  onChange={(e) =>
                                    setTechInputs((prev) => ({
                                      ...prev,
                                      [service.id]: e.target.value,
                                    }))
                                  }
                                />
                              </td>
                              <td>
                                <span
                                  className={`status ${(service.status || "Pending").toLowerCase().replace(/\s+/g, "-")}`}
                                >
                                  {service.status || "Pending"}
                                </span>
                              </td>
                              <td className="actions">
                                <button
                                  className="approve-btn"
                                  disabled={updatingId === service.id}
                                  onClick={() => updateService(service, "Scheduled")}
                                >
                                  Schedule
                                </button>
                                <button
                                  className="complete-btn"
                                  disabled={updatingId === service.id}
                                  onClick={() => updateService(service, "Completed")}
                                >
                                  Complete
                                </button>
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </div>
              )}

              {/* PRODUCTS */}
              {active === "Products" && (
                <div className="content-card">
                  <div className="card-heading">
                    <div>
                      <h3>Product Catalog Management</h3>
                      <p>
                        Manage retail & wholesale dealer pricing synced to Firestore ({products.length} items)
                      </p>
                    </div>
                    <div className="header-btn-group">
                      <button
                        className="btn-outline"
                        disabled={seeding}
                        onClick={handleSeedProducts}
                      >
                        {seeding ? "Seeding 52 items..." : "Seed 52 Products"}
                      </button>
                      <button className="btn-primary" onClick={openAddProduct}>
                        + Add Product
                      </button>
                    </div>
                  </div>

                  <div className="toolbar">
                    <input
                      className="search-input"
                      placeholder="Search product name or category..."
                      value={productSearch}
                      onChange={(e) => setProductSearch(e.target.value)}
                    />
                    <select
                      className="filter-select"
                      value={productCategoryFilter}
                      onChange={(e) => setProductCategoryFilter(e.target.value)}
                    >
                      <option value="All">All Categories</option>
                      {CATEGORIES.map((cat) => (
                        <option key={cat} value={cat}>
                          {cat}
                        </option>
                      ))}
                    </select>
                  </div>

                  {filteredProducts.length === 0 ? (
                    <div className="empty-state">
                      No products in Firestore yet. Click{" "}
                      <strong>Seed 52 Products</strong> above to populate the catalog in 1 click!
                    </div>
                  ) : (
                    <div className="table-wrap">
                      <table>
                        <thead>
                          <tr>
                            <th>Product</th>
                            <th>Category</th>
                            <th>Retail Price</th>
                            <th>Dealer Price</th>
                            <th>Stock</th>
                            <th>Action</th>
                          </tr>
                        </thead>
                        <tbody>
                          {filteredProducts.map((product) => (
                            <tr key={product.id}>
                              <td>
                                <strong>{product.name || "Unnamed Product"}</strong>
                                {product.description && (
                                  <div className="sub-cell">{product.description.slice(0, 60)}</div>
                                )}
                              </td>
                              <td>{product.category || "—"}</td>
                              <td>{money(product.price ?? 0)}</td>
                              <td>
                                <span className="wholesale-pill">
                                  {money(
                                    product.wholesalePrice ??
                                      Math.round(Number(product.price || 0) * 0.75),
                                  )}
                                </span>
                              </td>
                              <td>{product.stock ?? 50}</td>
                              <td className="actions">
                                <button
                                  className="approve-btn"
                                  onClick={() => openEditProduct(product)}
                                >
                                  Edit
                                </button>
                                <button
                                  className="reject-btn"
                                  disabled={updatingId === product.id}
                                  onClick={() => handleDeleteProduct(product)}
                                >
                                  Delete
                                </button>
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  )}
                </div>
              )}
            </>
          )}

          <footer>AquaCare Admin Console · Live Firebase Firestore · 2026</footer>
        </div>
      </main>

      {productModalOpen && (
        <div className="modal-backdrop" onClick={() => setProductModalOpen(false)}>
          <div className="modal-card" onClick={(e) => e.stopPropagation()}>
            <h3>{editingProductId ? "Edit Product" : "Add New Product"}</h3>
            <form onSubmit={handleSaveProduct} className="modal-form">
              <label>Product Name</label>
              <input
                required
                value={productForm.name}
                onChange={(e) =>
                  setProductForm((f) => ({ ...f, name: e.target.value }))
                }
                placeholder="e.g. AquaPure Copper RO Purifier"
              />

              <div className="form-row-2">
                <div>
                  <label>Category</label>
                  <select
                    value={productForm.category}
                    onChange={(e) =>
                      setProductForm((f) => ({ ...f, category: e.target.value }))
                    }
                  >
                    {CATEGORIES.map((cat) => (
                      <option key={cat} value={cat}>
                        {cat}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label>Stock</label>
                  <input
                    type="number"
                    value={productForm.stock}
                    onChange={(e) =>
                      setProductForm((f) => ({ ...f, stock: e.target.value }))
                    }
                  />
                </div>
              </div>

              <div className="form-row-2">
                <div>
                  <label>Customer Price (₹)</label>
                  <input
                    type="number"
                    required
                    value={productForm.price}
                    onChange={(e) =>
                      setProductForm((f) => ({ ...f, price: e.target.value }))
                    }
                  />
                </div>
                <div>
                  <label>Dealer Wholesale Price (₹)</label>
                  <input
                    type="number"
                    value={productForm.wholesalePrice}
                    onChange={(e) =>
                      setProductForm((f) => ({
                        ...f,
                        wholesalePrice: e.target.value,
                      }))
                    }
                  />
                </div>
              </div>

              <label>Cloudinary / ImgBB Image URL (optional)</label>
              <input
                value={productForm.imageUrl}
                onChange={(e) =>
                  setProductForm((f) => ({ ...f, imageUrl: e.target.value }))
                }
                placeholder="https://res.cloudinary.com/..."
              />

              <label>Description</label>
              <textarea
                rows={3}
                value={productForm.description}
                onChange={(e) =>
                  setProductForm((f) => ({ ...f, description: e.target.value }))
                }
                placeholder="Key specs, stages, warranty..."
              />

              <div className="modal-actions">
                <button
                  type="button"
                  className="btn-outline"
                  onClick={() => setProductModalOpen(false)}
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="btn-primary"
                  disabled={Boolean(updatingId)}
                >
                  {editingProductId ? "Save Changes" : "Create Product"}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

function OrderTable({ orders, updateOrder, money, updatingId, onCopyId }) {
  return (
    <div className="table-wrap">
      <table>
        <thead>
          <tr>
            <th>Order ID</th>
            <th>Customer / Role</th>
            <th>Product(s) & Payment</th>
            <th>Amount</th>
            <th>Delivery Address</th>
            <th>Status</th>
            <th>Update</th>
          </tr>
        </thead>
        <tbody>
          {orders.map((order) => (
            <tr key={order.id}>
              <td>
                <button
                  className="id-chip"
                  onClick={() => onCopyId?.(order.id)}
                  title="Copy full Firestore Order ID"
                >
                  {order.id.slice(0, 10)}…
                </button>
                <div className="sub-cell">{order.date || "—"}</div>
              </td>
              <td>
                <strong>{order.customer || "—"}</strong>
                <div>
                  <span className={`role-pill ${order.isBulkOrder ? "dealer" : "customer"}`}>
                    {order.isBulkOrder ? "Dealer Bulk" : "Customer"}
                  </span>
                </div>
              </td>
              <td>
                <div>{order.product || "—"}</div>
                <div className="sub-cell">
                  {order.paymentId ? `Pay: ${order.paymentId}` : order.paymentMethod}
                </div>
              </td>
              <td>
                <strong>{money(order.amount)}</strong>
              </td>
              <td>
                <div className="address-cell">{order.address || "Store / Standard"}</div>
                {order.lat != null && order.lng != null && (
                  <a
                    className="map-link"
                    href={`https://www.openstreetmap.org/?mlat=${order.lat}&mlon=${order.lng}#map=16/${order.lat}/${order.lng}`}
                    target="_blank"
                    rel="noreferrer"
                  >
                    View on OSM ↗
                  </a>
                )}
              </td>
              <td>
                <span className={`status ${(order.status || "Pending").toLowerCase()}`}>
                  {order.status || "Pending"}
                </span>
              </td>
              <td>
                <select
                  value={order.status || "Pending"}
                  disabled={updatingId === order.id}
                  onChange={(event) => updateOrder(order, event.target.value)}
                >
                  <option>Pending</option>
                  <option>Processing</option>
                  <option>Shipped</option>
                  <option>Delivered</option>
                  <option>Cancelled</option>
                </select>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

export default function App() {
  return (
    <AdminGate>
      <AdminDashboard />
    </AdminGate>
  );
}
