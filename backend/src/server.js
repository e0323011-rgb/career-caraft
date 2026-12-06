import connectDB from "./config/db.js";
import "dotenv/config";
import app from "./app.js";

const PORT = process.env.PORT || 5000;

connectDB()
  .then(async () => {

    app.listen(PORT);
  })
  .catch((err) => {
    console.error("❌ MongoDB connection failed:", err.message);
    process.exit(1);
  });
