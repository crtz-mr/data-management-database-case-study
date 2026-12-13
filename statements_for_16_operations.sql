USE GreenwoodCulturalAssociation;
GO

SET XACT_ABORT ON;
GO

-- OPERATIONS --

-- Operation 1: Booking tickets
 
DECLARE @phone          VARCHAR(20) = '+358401234567';
DECLARE @client_name    VARCHAR(100) = 'Emma Virtanen';
DECLARE @event_id       INT = 1;
DECLARE @tickets        INT = 2;
DECLARE @booking_number VARCHAR(50) = 'B2026-0101';
DECLARE @client_id      INT;
DECLARE @capacity       INT;
DECLARE @reserved       INT;

BEGIN TRANSACTION;

-- find the client by phone number

-- my question: do we need ro make client_phone_number UNOQUE?
SELECT TOP 1 @client_id = client_id
FROM Client
WHERE client_phone_number = @phone
ORDER BY client_id;

/* version if client_phone_number is UNIQUE 
SELECT @client_id = client_id
FROM Client
WHERE client_phone_number = @phone;
*/

-- new phone number = new client
IF @client_id IS NULL
BEGIN
    INSERT INTO Client (client_name, client_phone_number)
    VALUES (@client_name, @phone);
    SET @client_id = SCOPE_IDENTITY();
END

-- lock the event and get the venue capacity (only if the event is not cancelled)
SELECT @capacity = v.venue_capacity
FROM Event e WITH (UPDLOCK)
JOIN Venue v ON v.venue_id = e.venue_id
WHERE e.event_id = @event_id AND e.isCancelled = 0;

-- seats already taken by unpaid and paid bookings
SELECT @reserved = ISNULL(SUM(number_of_tickets), 0)
FROM Booking
WHERE event_id = @event_id AND booking_status IN ('unpaid', 'paid');

IF @capacity IS NULL
BEGIN
    PRINT 'Booking failed: the event does not exist or is cancelled.';
    ROLLBACK;
END

ELSE IF EXISTS (SELECT 1 FROM Booking WHERE event_id = @event_id AND client_id = @client_id)
BEGIN
    PRINT 'Booking failed: this client already has a booking for this event.';
    ROLLBACK;
END
ELSE IF @reserved + @tickets > @capacity
BEGIN
    PRINT 'Booking failed: not enough free seats.';
    ROLLBACK;
END
ELSE
BEGIN
    INSERT INTO Booking (booking_number, booking_date, number_of_tickets,
                         booking_status, event_id, client_id)
    VALUES (@booking_number, CAST(GETDATE() AS DATE), @tickets,
            'unpaid', @event_id, @client_id);
    COMMIT;
    PRINT 'Booking ' + @booking_number + ' created.';
END
GO


-- Operation 2: Changing the number of tickets in a booking

DECLARE @booking_number VARCHAR(50) = 'B2026-0101';
DECLARE @new_tickets    INT = 4;
DECLARE @event_id       INT;
DECLARE @capacity       INT;
DECLARE @reserved_other INT;

BEGIN TRANSACTION;

-- find the booking (only if unpaid) and lock its event
SELECT @event_id = b.event_id, @capacity = v.venue_capacity
FROM Booking b
JOIN Event e WITH (UPDLOCK) ON e.event_id = b.event_id
JOIN Venue v ON v.venue_id = e.venue_id
WHERE b.booking_number = @booking_number AND b.booking_status = 'unpaid';

-- seats taken by all the other bookings of the same event
SELECT @reserved_other = ISNULL(SUM(number_of_tickets), 0)
FROM Booking
WHERE event_id = @event_id
  AND booking_status IN ('unpaid', 'paid')
  AND booking_number <> @booking_number;

IF @event_id IS NULL
BEGIN
    PRINT 'Change failed: booking not found or already paid.';
    ROLLBACK;
END
ELSE IF @reserved_other + @new_tickets > @capacity
BEGIN
    PRINT 'Change failed: not enough free seats.';
    ROLLBACK;
END
ELSE
BEGIN
    UPDATE Booking
    SET number_of_tickets = @new_tickets
    WHERE booking_number = @booking_number;
    COMMIT;
    PRINT 'Number of tickets changed.';
END
GO


-- Operation 3: Changing the booking status to "sold" when the tickets are purchased
 
UPDATE Booking
SET booking_status = 'paid'
WHERE booking_number = 'B2026-0101'
  AND booking_status = 'unpaid';
GO


-- Operation 4: Cancelling a ticket booking
  
DELETE FROM Booking
WHERE booking_number = 'B2026-0102'
  AND booking_status = 'unpaid';
GO


-- Operation 5: Removing unpurchased bookings four days after booking

DELETE FROM Booking
WHERE booking_status = 'unpaid'
  AND booking_date < DATEADD(DAY, -4, CAST(GETDATE() AS DATE));
GO

-- Operation 6: Changing the status of an event to "cancelled"

UPDATE Event
SET isCancelled = 1
WHERE event_id = 3;
GO


-- Operation 7: Refunding clients in the case of a cancelled event

DECLARE @event_id INT = 3;

BEGIN TRANSACTION;

UPDATE b
SET b.booking_status = 'refunded'
FROM Booking b
JOIN Event e ON e.event_id = b.event_id
WHERE b.event_id = @event_id
  AND e.isCancelled = 1
  AND b.booking_status = 'paid';

DELETE b
FROM Booking b
JOIN Event e ON e.event_id = b.event_id
WHERE b.event_id = @event_id
  AND e.isCancelled = 1
  AND b.booking_status = 'unpaid';

COMMIT;
GO



-- QUERIES --

-- Query 1: What is Taylor Swift's contact email?

SELECT artist_name, artist_email
FROM Artist
WHERE artist_name = 'Taylor Swift';


-- Query 2: Which artists are scheduled to perform in the Jazz Night event on 30.11.2026?

SELECT a.artist_name
FROM Artist a
JOIN EventArtist ea ON ea.artist_id = a.artist_id
JOIN Event e ON e.event_id = ea.event_id
WHERE e.event_name = 'Jazz Night'
  AND e.event_date = '2026-11-30'
ORDER BY a.artist_name;


-- Query 3: What is the venue name and address for Billie Eilish's concert on 25.3.2027?
 
SELECT v.venue_name, v.venue_location
FROM Venue v
JOIN Event e ON e.venue_id = v.venue_id
JOIN EventArtist ea ON ea.event_id = e.event_id
JOIN Artist a ON a.artist_id = ea.artist_id
WHERE a.artist_name = 'Billie Eilish'
  AND e.event_date = '2027-03-25';


-- Query 4: When is Imagine Dragons' performance in Greenwood, and what are their special requests for catering?
   
SELECT e.event_name, e.event_date, e.event_time, v.venue_name,
       a.artist_specific_request
FROM Artist a
JOIN EventArtist ea ON ea.artist_id = a.artist_id
JOIN Event e ON e.event_id = ea.event_id
JOIN Venue v ON v.venue_id = e.venue_id
WHERE a.artist_name = 'Imagine Dragons'
  AND e.isCancelled = 0
ORDER BY e.event_date;


-- Query 5: What events are coming up this year?

SELECT e.event_name, e.event_date, e.event_time, v.venue_name
FROM Event e
JOIN Venue v ON v.venue_id = e.venue_id
WHERE e.event_date >= CAST(GETDATE() AS DATE)
  AND YEAR(e.event_date) = YEAR(GETDATE())
  AND e.isCancelled = 0
ORDER BY e.event_date, e.event_time;


-- Query 6: What dance performances are coming up this year?
   

   -- my question: do we need to have an event type column? 
   -- Query 6 asks for dance performances, and the requirements say the association has concerts, theatre, dance and more.
   -- Without a type we can only search the event name for "dance".

      a type we can only search the event name for "dance".
      the association has concerts, theatre, dance and more. Without
      a type we can only search the event name for "dance".
      Query 6 asks for "dance performances", and the requirements say
      the association has concerts, theatre, dance and more. Without
      a type we can only search the event name for "dance".

SELECT e.event_name, e.event_date, e.event_time, v.venue_name
FROM Event e
JOIN Venue v ON v.venue_id = e.venue_id

WHERE e.event_type LIKE '%dance%'
  AND e.event_date >= CAST(GETDATE() AS DATE)
  AND YEAR(e.event_date) = YEAR(GETDATE())
  AND e.isCancelled = 0
ORDER BY e.event_date, e.event_time;

/* version with event_type ( so we can  find every dance performance)
SELECT e.event_name, e.event_date, e.event_time, v.venue_name
FROM Event e
JOIN Venue v ON v.venue_id = e.venue_id
WHERE e.event_type = 'dance'
  AND e.event_date >= CAST(GETDATE() AS DATE)
  AND YEAR(e.event_date) = YEAR(GETDATE())
  AND e.isCancelled = 0
ORDER BY e.event_date, e.event_time;
*/


-- Query 7: How many tickets have been sold so far for The Weeknd's concert scheduled for 5.2.2027?
  
SELECT e.event_name, ISNULL(SUM(b.number_of_tickets), 0) AS tickets_sold
FROM Event e
JOIN EventArtist ea ON ea.event_id = e.event_id
JOIN Artist a ON a.artist_id = ea.artist_id
LEFT JOIN Booking b ON b.event_id = e.event_id AND b.booking_status = 'paid'
WHERE a.artist_name = 'The Weeknd'
  AND e.event_date = '2027-02-05'
GROUP BY e.event_name;


-- Query 8: How many tickets remain for Harry Styles' concert on 12.9.2026?
  
SELECT e.event_name,
       v.venue_capacity,
       ISNULL(SUM(b.number_of_tickets), 0) AS tickets_taken,
       v.venue_capacity - ISNULL(SUM(b.number_of_tickets), 0) AS tickets_remaining
FROM Event e
JOIN Venue v ON v.venue_id = e.venue_id
JOIN EventArtist ea ON ea.event_id = e.event_id
JOIN Artist a ON a.artist_id = ea.artist_id
LEFT JOIN Booking b ON b.event_id = e.event_id
                   AND b.booking_status IN ('unpaid', 'paid')
WHERE a.artist_name = 'Harry Styles'
  AND e.event_date = '2026-09-12'
GROUP BY e.event_name, v.venue_capacity;


-- Query 9: How much revenue has the Greenwood Association generated from ticket sales this year?
   
SELECT ISNULL(SUM(b.number_of_tickets * e.event_ticket_price), 0) AS revenue_this_year
FROM Booking b
JOIN Event e ON e.event_id = b.event_id
WHERE b.booking_status = 'paid'
  AND YEAR(b.booking_date) = YEAR(GETDATE());
GO
