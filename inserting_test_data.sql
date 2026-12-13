
--TEST DATA - GREENWOOD CULTURAL ASSOCIATION
--Purpose: Insert sample records into all 6 tables for testing and submission.

USE GreenwoodCulturalAssociation;
GO

-- SAFETY CHECK: stop if any of the six tables already contains data.
IF EXISTS (SELECT 1 FROM dbo.Client)
   OR EXISTS (SELECT 1 FROM dbo.Artist)
   OR EXISTS (SELECT 1 FROM dbo.Venue)
   OR EXISTS (SELECT 1 FROM dbo.Event)
   OR EXISTS (SELECT 1 FROM dbo.EventArtist)
   OR EXISTS (SELECT 1 FROM dbo.Booking)
BEGIN
    THROW 50001,
      'Stop: one or more tables already contain data. Run this test-data script only on an empty database.',
      1;
END;
GO

-- 1. CLIENT
INSERT INTO dbo.Client (client_name, client_phone_number)
VALUES
    ('Emma Virtanen', '+358401234567'),
    ('John Smith', '+358401234568'),
    ('Anna Brown', '+358401234569');
GO

-- 2. ARTIST
INSERT INTO dbo.Artist
    (artist_name, artist_email, artist_phone_number, artist_specific_request)
VALUES
    ('Taylor Swift', 'taylor.swift@example.com', '+358401111111', NULL),
    ('Billie Eilish', 'billie.eilish@example.com', '+358402222222', NULL),
    ('Imagine Dragons', 'imagine.dragons@example.com', '+358403333333',
     'Vegetarian catering and bottled water'),
    ('The Weeknd', 'the.weeknd@example.com', '+358404444444', NULL),
    ('Harry Styles', 'harry.styles@example.com', '+358405555555', NULL),
    ('Aurora Dance Company', 'aurora.dance@example.com', '+358406666666',
     'A large backstage changing area');
GO

-- 3. VENUE
INSERT INTO dbo.Venue (venue_name, venue_capacity, venue_location)
VALUES
    ('Greenwood Hall', 60, 'Greenwood, Helsinki, Finland'),
    ('Helsinki Arena', 250, 'Pasila, Helsinki, Finland'),
    ('Central Concert Hall', 600, 'Helsinki, Finland');
GO

-- 4. EVENT
-- The insert order is intentional: Event ID 1 and Event ID 3 are used
-- explicitly in Anna's Operations.
INSERT INTO dbo.Event
    (event_name, event_date, event_time, event_ticket_price,
     isCancelled, venue_id, event_type)
VALUES
    ('Taylor Swift Concert', '2026-12-20', '19:00', 120.00,
     0, (SELECT venue_id FROM dbo.Venue WHERE venue_name = 'Helsinki Arena'), 'concert'),

    ('Jazz Night', '2026-11-30', '20:00', 45.00,
     0, (SELECT venue_id FROM dbo.Venue WHERE venue_name = 'Greenwood Hall'), 'concert'),

    ('Greenwood Charity Concert', '2026-12-25', '18:00', 35.00,
     0, (SELECT venue_id FROM dbo.Venue WHERE venue_name = 'Greenwood Hall'), 'concert'),

    ('Billie Eilish Concert', '2027-03-25', '19:30', 110.00,
     0, (SELECT venue_id FROM dbo.Venue WHERE venue_name = 'Central Concert Hall'), 'concert'),

    ('Imagine Dragons Live in Greenwood', '2027-01-15', '19:00', 95.00,
     0, (SELECT venue_id FROM dbo.Venue WHERE venue_name = 'Greenwood Hall'), 'concert'),

    ('The Weeknd Concert', '2027-02-05', '20:00', 105.00,
     0, (SELECT venue_id FROM dbo.Venue WHERE venue_name = 'Helsinki Arena'), 'concert'),

    ('Harry Styles Concert', '2026-09-12', '19:00', 100.00,
     0, (SELECT venue_id FROM dbo.Venue WHERE venue_name = 'Central Concert Hall'), 'concert'),

    ('Contemporary Dance Performance', '2026-12-22', '18:30', 40.00,
     0, (SELECT venue_id FROM dbo.Venue WHERE venue_name = 'Greenwood Hall'), 'dance');
GO

-- 5. EVENTARTIST
-- Connect artists to their events using names instead of hard-coded artist IDs.
INSERT INTO dbo.EventArtist (event_id, artist_id)
SELECT e.event_id, a.artist_id
FROM dbo.Event AS e
CROSS JOIN dbo.Artist AS a
WHERE (e.event_name = 'Taylor Swift Concert' AND a.artist_name = 'Taylor Swift')
   OR (e.event_name = 'Jazz Night' AND a.artist_name IN
       ('Aurora Dance Company', 'Taylor Swift'))
   OR (e.event_name = 'Greenwood Charity Concert' AND a.artist_name = 'Taylor Swift')
   OR (e.event_name = 'Billie Eilish Concert' AND a.artist_name = 'Billie Eilish')
   OR (e.event_name = 'Imagine Dragons Live in Greenwood' AND a.artist_name = 'Imagine Dragons')
   OR (e.event_name = 'The Weeknd Concert' AND a.artist_name = 'The Weeknd')
   OR (e.event_name = 'Harry Styles Concert' AND a.artist_name = 'Harry Styles')
   OR (e.event_name = 'Contemporary Dance Performance' AND a.artist_name = 'Aurora Dance Company');
GO

-- 6. BOOKING
-- B2026-0101 is intentionally omitted because Anna's Operation 1 creates it.
-- B2026-0102 is unpaid so Operation 4 can delete it.
-- B2026-0103 is an old unpaid booking so Operation 5 can delete it.
-- Event ID 3 has one paid and one recent unpaid booking for Operation 7.
INSERT INTO dbo.Booking
    (booking_number, booking_date, number_of_tickets,
     booking_status, event_id, client_id)
VALUES
    ('B2026-0102', CAST(GETDATE() AS DATE), 2, 'unpaid',
     2, (SELECT client_id FROM dbo.Client WHERE client_name = 'John Smith')),

    ('B2026-0103', DATEADD(DAY, -10, CAST(GETDATE() AS DATE)), 3, 'unpaid',
     2, (SELECT client_id FROM dbo.Client WHERE client_name = 'Anna Brown')),

    ('B2026-0104', DATEADD(DAY, -2, CAST(GETDATE() AS DATE)), 4, 'paid',
     3, (SELECT client_id FROM dbo.Client WHERE client_name = 'John Smith')),

    ('B2026-0105', CAST(GETDATE() AS DATE), 2, 'unpaid',
     3, (SELECT client_id FROM dbo.Client WHERE client_name = 'Anna Brown')),

    ('B2026-0106', DATEADD(DAY, -1, CAST(GETDATE() AS DATE)), 20, 'paid',
     6, (SELECT client_id FROM dbo.Client WHERE client_name = 'Emma Virtanen')),

    ('B2026-0107', DATEADD(DAY, -3, CAST(GETDATE() AS DATE)), 15, 'paid',
     7, (SELECT client_id FROM dbo.Client WHERE client_name = 'John Smith')),

    ('B2026-0108', DATEADD(DAY, -1, CAST(GETDATE() AS DATE)), 5, 'unpaid',
     7, (SELECT client_id FROM dbo.Client WHERE client_name = 'Anna Brown'));
GO

-- 7. VERIFY THE INSERTED TEST DATA
SELECT * FROM dbo.Client ORDER BY client_id;
SELECT * FROM dbo.Artist ORDER BY artist_id;
SELECT * FROM dbo.Venue ORDER BY venue_id;
SELECT * FROM dbo.Event ORDER BY event_id;
SELECT * FROM dbo.EventArtist ORDER BY event_id, artist_id;
SELECT * FROM dbo.Booking ORDER BY booking_number;
GO
