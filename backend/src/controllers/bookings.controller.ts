import { Request, Response } from "express";
import { db } from "../config/db";
import {
  bookings,
  bookingServices,
  cages,
  services,
  bookingStatusHistory,
  careUpdates,
} from "../config/schema";
import { createBookingSchema } from "../validations/booking.validation";
import { eq, and, lt, gt, desc, inArray } from "drizzle-orm";

const MILLISECONDS_PER_DAY = 24 * 60 * 60 * 1000;
const validStatuses = ["approved", "rejected", "completed", "cancelled"];

interface AuthenticatedRequest extends Request {
  user?: { id: number; role: string; [key: string]: any };
}

export const createBooking = async (
  req: AuthenticatedRequest,
  res: Response,
) => {
  try {
    const userId = req.user?.id;
    if (!userId)
      return res.status(401).json({ success: false, message: "Unauthorized" });

    const parsed = createBookingSchema.safeParse(req.body);
    if (!parsed.success) {
      return res.status(400).json({
        success: false,
        message: "Data tidak valid.",
        errors: parsed.error.flatten().fieldErrors,
      });
    }

    const cage = await db.query.cages.findFirst({
      where: eq(cages.id, parsed.data.cageId),
    });
    if (!cage || !cage.isAvailable) {
      return res
        .status(404)
        .json({ success: false, message: "Kandang tidak tersedia." });
    }

    const checkIn = new Date(parsed.data.checkInDate);
    const checkOut = new Date(parsed.data.checkOutDate);
    const durationMs = checkOut.getTime() - checkIn.getTime();
    const durationDays = Math.ceil(durationMs / MILLISECONDS_PER_DAY);

    if (durationDays <= 0) {
      return res.status(400).json({
        success: false,
        message: "Tanggal checkout harus setelah checkin.",
      });
    }

    const serviceIds = [
      ...new Set(
        parsed.data.serviceIds ??
          (parsed.data.serviceId ? [parsed.data.serviceId] : []),
      ),
    ];
    const selectedServices = serviceIds.length
      ? await db
          .select({
            id: services.id,
            name: services.name,
            price: services.price,
          })
          .from(services)
          .where(inArray(services.id, serviceIds))
      : [];

    if (selectedServices.length !== serviceIds.length) {
      return res.status(400).json({
        success: false,
        message: "Salah satu layanan tidak ditemukan.",
      });
    }
    const totalPrice =
      cage.price * durationDays +
      selectedServices.reduce((total, service) => total + service.price, 0);

    const conflict = await db.query.bookings.findFirst({
      where: and(
        eq(bookings.cageId, parsed.data.cageId),
        lt(bookings.checkInDate, parsed.data.checkOutDate as string),
        gt(bookings.checkOutDate, parsed.data.checkInDate as string),
      ),
    });

    if (conflict) {
      return res.status(409).json({
        success: false,
        message: "Kandang sudah dibooking di tanggal tersebut.",
      });
    }

    const [newBooking] = await db
      .insert(bookings)
      .values({
        userId,
        cageId: parsed.data.cageId,
        serviceId: serviceIds[0] ?? null,
        petName: parsed.data.petName,
        petType: parsed.data.petType,
        petDescription: parsed.data.petDescription || "",
        checkInDate: parsed.data.checkInDate,
        checkOutDate: parsed.data.checkOutDate,
        durationDays,
        totalPrice,
        status: "pending",
      })
      .$returningId();

    if (serviceIds.length > 0) {
      await db.insert(bookingServices).values(
        serviceIds.map((serviceId) => ({
          bookingId: newBooking.id,
          serviceId,
        })),
      );
    }

    await db.insert(bookingStatusHistory).values({
      bookingId: newBooking.id,
      status: "pending",
      note: "Booking diajukan oleh user.",
    });

    const bookingDetail = await db.query.bookings.findFirst({
      where: eq(bookings.id, newBooking.id),
    });

    return res.status(201).json({
      success: true,
      message: "Booking berhasil diajukan.",
      data: {
        ...bookingDetail,
        serviceIds,
        services: selectedServices,
      },
    });
  } catch (error) {
    console.error(error);
    return res
      .status(500)
      .json({ success: false, message: "Terjadi kesalahan pada server." });
  }
};

export const getBookingById = async (
  req: AuthenticatedRequest,
  res: Response,
) => {
  try {
    const id = Number(req.params.id);
    if (isNaN(id) || id <= 0)
      return res
        .status(400)
        .json({ success: false, message: "ID tidak valid" });

    const userId = req.user?.id;
    const isAdmin = req.user?.role === "admin";

    const booking = await db.query.bookings.findFirst({
      where: eq(bookings.id, id),
    });
    if (!booking)
      return res
        .status(404)
        .json({ success: false, message: "Booking tidak ditemukan" });

    if (!isAdmin && booking.userId !== userId) {
      return res.status(403).json({ success: false, message: "Akses ditolak" });
    }

    const statusHistory = await db
      .select()
      .from(bookingStatusHistory)
      .where(eq(bookingStatusHistory.bookingId, id))
      .orderBy(desc(bookingStatusHistory.createdAt));

    const journals = await db
      .select()
      .from(careUpdates)
      .where(eq(careUpdates.bookingId, id))
      .orderBy(desc(careUpdates.createdAt));

    let bookingServicesList = await db
      .select({
        id: services.id,
        name: services.name,
        price: services.price,
      })
      .from(bookingServices)
      .innerJoin(services, eq(bookingServices.serviceId, services.id))
      .where(eq(bookingServices.bookingId, id));

    if (bookingServicesList.length === 0 && booking.serviceId != null) {
      const legacyService = await db.query.services.findFirst({
        where: eq(services.id, booking.serviceId),
      });
      if (legacyService) {
        bookingServicesList = [
          {
            id: legacyService.id,
            name: legacyService.name,
            price: legacyService.price,
          },
        ];
      }
    }

    return res.status(200).json({
      success: true,
      message: "Detail booking berhasil diambil.",
      data: {
        ...booking,
        serviceIds: bookingServicesList.map((service) => service.id),
        services: bookingServicesList,
        statusHistory,
        journals,
      },
    });
  } catch (error) {
    console.error(error);
    return res
      .status(500)
      .json({ success: false, message: "Terjadi kesalahan pada server." });
  }
};

export const getMyBookings = async (
  req: AuthenticatedRequest,
  res: Response,
) => {
  try {
    const userId = req.user?.id;
    const isAdmin = req.user?.role === "admin";

    if (!userId) {
      return res.status(401).json({ success: false, message: "Unauthorized" });
    }

    const statusFilter = req.query.status as string | undefined;
    let myBookings;

    if (isAdmin) {
      if (statusFilter) {
        myBookings = await db
          .select()
          .from(bookings)
          .where(eq(bookings.status, statusFilter as any))
          .orderBy(desc(bookings.createdAt));
      } else {
        myBookings = await db
          .select()
          .from(bookings)
          .orderBy(desc(bookings.createdAt));
      }
    } else {
      if (statusFilter) {
        myBookings = await db
          .select()
          .from(bookings)
          .where(
            and(
              eq(bookings.userId, userId),
              eq(bookings.status, statusFilter as any),
            ),
          )
          .orderBy(desc(bookings.createdAt));
      } else {
        myBookings = await db
          .select()
          .from(bookings)
          .where(eq(bookings.userId, userId))
          .orderBy(desc(bookings.createdAt));
      }
    }

    return res.status(200).json({
      success: true,
      message: "Daftar booking berhasil diambil.",
      data: myBookings,
    });
  } catch (error) {
    console.error(error);
    return res
      .status(500)
      .json({ success: false, message: "Terjadi kesalahan pada server." });
  }
};

// PATCH /bookings/:id/status
export const updateBookingStatus = async (
  req: AuthenticatedRequest,
  res: Response,
) => {
  try {
    const userId = req.user?.id;
    const isAdmin = req.user?.role === "admin";

    if (!userId || !isAdmin) {
      return res.status(403).json({
        success: false,
        message: "Hanya admin yang boleh ubah status.",
      });
    }

    const bookingId = Number(req.params.id);
    const { status, note } = req.body;

    if (!validStatuses.includes(status)) {
      return res
        .status(400)
        .json({ success: false, message: "Status tidak valid." });
    }

    // Cek booking exists
    const booking = await db.query.bookings.findFirst({
      where: eq(bookings.id, bookingId),
    });
    if (!booking)
      return res
        .status(404)
        .json({ success: false, message: "Booking tidak ditemukan." });

    await db.update(bookings).set({ status }).where(eq(bookings.id, bookingId));

    await db.insert(bookingStatusHistory).values({
      bookingId,
      status,
      note: note || `Status diubah menjadi ${status} oleh admin.`,
    });

    const updatedBooking = await db.query.bookings.findFirst({
      where: eq(bookings.id, bookingId),
    });

    return res.status(200).json({
      success: true,
      message: "Status booking berhasil diperbarui.",
      data: updatedBooking,
    });
  } catch (error) {
    console.error(error);
    return res
      .status(500)
      .json({ success: false, message: "Terjadi kesalahan pada server." });
  }
};
