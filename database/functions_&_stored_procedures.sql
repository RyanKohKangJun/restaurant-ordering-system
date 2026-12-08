--
-- PostgreSQL database dump
--

\restrict zvwe9Q5GKFZN3t3JE2xav51qbsv4kxttrAHfCb1nsvsVuKaREhcxMKk9iyHDn1i

-- Dumped from database version 17.9
-- Dumped by pg_dump version 17.9

-- Started on 2026-08-14 15:35:59

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 227 (class 1259 OID 57712)
-- Name: feedback; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.feedback (
    feedback_id integer NOT NULL,
    member_id integer NOT NULL,
    order_id integer NOT NULL,
    product_id integer NOT NULL,
    rating integer NOT NULL,
    comment_text character varying(500) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT feedback_rating_check CHECK (((rating >= 1) AND (rating <= 5)))
);


--
-- TOC entry 248 (class 1255 OID 57758)
-- Name: create_feedback(integer, integer, integer, integer, character varying); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_feedback(p_member_id integer, p_order_id integer, p_product_id integer, p_rating integer, p_comment_text character varying) RETURNS SETOF public.feedback
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be between 1 and 5.';
    END IF;

    IF p_comment_text IS NULL OR TRIM(p_comment_text) = '' THEN
        RAISE EXCEPTION 'Comment cannot be empty.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM sale_order so
        JOIN sale_order_item soi ON soi.order_id = so.order_id
        WHERE so.order_id = p_order_id
          AND so.member_id = p_member_id
          AND so.status = 'COMPLETED'
          AND soi.product_id = p_product_id
    ) THEN
        RAISE EXCEPTION 'You can only leave feedback for items in your own completed orders.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM feedback f
        WHERE f.member_id = p_member_id
          AND f.order_id = p_order_id
          AND f.product_id = p_product_id
    ) THEN
        RAISE EXCEPTION 'You have already submitted feedback for this item in this order.';
    END IF;

    RETURN QUERY
    INSERT INTO feedback (member_id, order_id, product_id, rating, comment_text)
    VALUES (p_member_id, p_order_id, p_product_id, p_rating, p_comment_text)
    RETURNING *;
END;
$$;


--
-- TOC entry 229 (class 1259 OID 57740)
-- Name: response; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.response (
    response_id integer NOT NULL,
    feedback_id integer NOT NULL,
    member_id integer NOT NULL,
    response_text character varying(500) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    parent_response_id integer
);


--
-- TOC entry 253 (class 1255 OID 65841)
-- Name: create_response(integer, integer, character varying, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.create_response(p_feedback_id integer, p_member_id integer, p_response_text character varying, p_parent_response_id integer DEFAULT NULL::integer) RETURNS SETOF public.response
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_feedback_author INT;
BEGIN
    IF p_response_text IS NULL OR TRIM(p_response_text) = '' THEN
        RAISE EXCEPTION 'Response cannot be empty.';
    END IF;

    SELECT member_id INTO v_feedback_author
    FROM feedback
    WHERE feedback_id = p_feedback_id;

    IF v_feedback_author IS NULL THEN
        RAISE EXCEPTION 'The feedback you are responding to does not exist.';
    END IF;

    IF p_parent_response_id IS NULL THEN
        IF v_feedback_author = p_member_id THEN
            RAISE EXCEPTION 'You cannot respond to your own feedback.';
        END IF;
    ELSE
        IF NOT EXISTS (
            SELECT 1 FROM response
            WHERE response_id = p_parent_response_id
              AND feedback_id = p_feedback_id
        ) THEN
            RAISE EXCEPTION 'The response you are replying to does not exist in this feedback thread.';
        END IF;
    END IF;

    RETURN QUERY
    INSERT INTO response (feedback_id, member_id, response_text, parent_response_id)
    VALUES (p_feedback_id, p_member_id, p_response_text, p_parent_response_id)
    RETURNING *;
END;
$$;


--
-- TOC entry 251 (class 1255 OID 65834)
-- Name: delete_feedback(integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.delete_feedback(p_feedback_id integer, p_member_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM feedback
        WHERE feedback_id = p_feedback_id
          AND member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Feedback not found, or you do not have permission to delete it.';
    END IF;

    DELETE FROM feedback
    WHERE feedback_id = p_feedback_id
      AND member_id = p_member_id;

    RETURN TRUE;
END;
$$;


--
-- TOC entry 255 (class 1255 OID 65843)
-- Name: delete_response(integer, integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.delete_response(p_response_id integer, p_member_id integer) RETURNS boolean
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM response
        WHERE response_id = p_response_id
          AND member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Response not found, or you do not have permission to delete it.';
    END IF;

    DELETE FROM response
    WHERE response_id = p_response_id
      AND member_id = p_member_id;

    RETURN TRUE;
END;
$$;


--
-- TOC entry 249 (class 1255 OID 65832)
-- Name: get_feedback(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_feedback(p_member_id integer) RETURNS TABLE(feedback_id integer, order_id integer, product_id integer, product_name character varying, rating integer, comment_text character varying, created_at timestamp without time zone, updated_at timestamp without time zone)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT
        f.feedback_id,
        f.order_id,
        f.product_id,
        p.name AS product_name,
        f.rating,
        f.comment_text,
        f.created_at,
        f.updated_at
    FROM feedback f
    JOIN product p ON p.product_id = f.product_id
    WHERE f.member_id = p_member_id
    ORDER BY f.updated_at DESC;
END;
$$;


--
-- TOC entry 252 (class 1255 OID 65835)
-- Name: get_product_feedback(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_product_feedback(p_product_id integer) RETURNS TABLE(feedback_id integer, member_id integer, member_username character varying, rating integer, comment_text character varying, updated_at timestamp without time zone)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT
        f.feedback_id,
        f.member_id,
        m.username AS member_username,
        f.rating,
        f.comment_text,
        f.updated_at
    FROM feedback f
    JOIN member m ON m.member_id = f.member_id
    WHERE f.product_id = p_product_id
    ORDER BY f.updated_at DESC;
END;
$$;


--
-- TOC entry 254 (class 1255 OID 65842)
-- Name: get_response(integer); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_response(p_feedback_id integer) RETURNS TABLE(response_id integer, feedback_id integer, parent_response_id integer, member_id integer, member_username character varying, response_text character varying, created_at timestamp without time zone)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT
        r.response_id,
        r.feedback_id,
        r.parent_response_id,
        r.member_id,
        m.username AS member_username,
        r.response_text,
        r.created_at
    FROM response r
    JOIN member m ON m.member_id = r.member_id
    WHERE r.feedback_id = p_feedback_id
    ORDER BY r.created_at ASC;
END;
$$;


--
-- TOC entry 256 (class 1255 OID 65844)
-- Name: get_sale_order_summary(date, date, character varying, character varying, character varying); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.get_sale_order_summary(p_start_date date DEFAULT NULL::date, p_end_date date DEFAULT NULL::date, p_category character varying DEFAULT NULL::character varying, p_sort_by character varying DEFAULT 'order_date'::character varying, p_sort_order character varying DEFAULT 'DESC'::character varying) RETURNS TABLE(order_id integer, customer_name character varying, order_date timestamp without time zone, total_amount numeric, status character varying, product_count bigint, products_ordered text)
    LANGUAGE plpgsql
    AS $_$
DECLARE
    v_sort_col TEXT;
    v_sort_dir TEXT;
BEGIN
    -- Whitelist the sort column to prevent SQL injection and invalid input.
    -- (We build dynamic SQL for ORDER BY, so only known-safe values allowed.)
    v_sort_col := CASE lower(p_sort_by)
        WHEN 'order_date'    THEN 'order_date'
        WHEN 'total_amount'  THEN 'total_amount'
        WHEN 'customer_name' THEN 'customer_name'
        WHEN 'status'        THEN 'status'
        ELSE 'order_date'
    END;

    -- Whitelist direction.
    v_sort_dir := CASE upper(p_sort_order)
        WHEN 'ASC'  THEN 'ASC'
        WHEN 'DESC' THEN 'DESC'
        ELSE 'DESC'
    END;

    RETURN QUERY EXECUTE format($q$
        SELECT
            so.order_id,
            (m.first_name || ' ' || m.last_name)::VARCHAR AS customer_name,
            so.order_date,
            so.total_amount,
            so.status,
            COUNT(soi.order_item_id) AS product_count,
            STRING_AGG(DISTINCT p.name, ', ') AS products_ordered
        FROM sale_order so
        JOIN member m            ON m.member_id = so.member_id
        JOIN sale_order_item soi ON soi.order_id = so.order_id
        JOIN product p           ON p.product_id = soi.product_id
        WHERE ($1 IS NULL OR so.order_date::date >= $1)
          AND ($2 IS NULL OR so.order_date::date <= $2)
          AND ($3 IS NULL OR p.category = $3)
        GROUP BY so.order_id, m.first_name, m.last_name,
                 so.order_date, so.total_amount, so.status
        ORDER BY %s %s
    $q$, v_sort_col, v_sort_dir)
    USING p_start_date, p_end_date, p_category;
END;
$_$;


--
-- TOC entry 257 (class 1255 OID 99695)
-- Name: place_orders(integer); Type: PROCEDURE; Schema: public; Owner: -
--

CREATE PROCEDURE public.place_orders(IN p_cart_id integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_order_id   INT := NULL;
  v_member_id  INT;
  v_item       RECORD;
  v_subtotal   DECIMAL(10,2);
BEGIN
  SELECT member_id INTO v_member_id FROM cart WHERE cart_id = p_cart_id;

  FOR v_item IN
    SELECT ci.cart_item_id, ci.product_id, ci.quantity, p.price, p.is_available
    FROM cart_item ci
    JOIN product p ON p.product_id = ci.product_id
    WHERE ci.cart_id = p_cart_id
  LOOP
    IF v_item.is_available THEN
      -- Lazily create the order only on the first successfully processed item
      IF v_order_id IS NULL THEN
        INSERT INTO sale_order (member_id, status, total_amount)
        VALUES (v_member_id, 'PACKING', 0)
        RETURNING order_id INTO v_order_id;
      END IF;

      v_subtotal := v_item.price * v_item.quantity;

      INSERT INTO sale_order_item (order_id, product_id, quantity, unit_price, subtotal)
      VALUES (v_order_id, v_item.product_id, v_item.quantity, v_item.price, v_subtotal);

      UPDATE sale_order
      SET total_amount = total_amount + v_subtotal
      WHERE order_id = v_order_id;

      DELETE FROM cart_item WHERE cart_item_id = v_item.cart_item_id;

      -- Commit this item's work now, so it's permanent even if a later item in the loop fails
      COMMIT;
    END IF;
    -- If not available: do nothing, loop continues to the next item automatically
  END LOOP;
END;
$$;


--
-- TOC entry 250 (class 1255 OID 65833)
-- Name: update_feedback(integer, integer, integer, character varying); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.update_feedback(p_feedback_id integer, p_member_id integer, p_rating integer, p_comment_text character varying) RETURNS SETOF public.feedback
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be between 1 and 5.';
    END IF;

    IF p_comment_text IS NULL OR TRIM(p_comment_text) = '' THEN
        RAISE EXCEPTION 'Comment cannot be empty.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM feedback
        WHERE feedback_id = p_feedback_id
          AND member_id = p_member_id
    ) THEN
        RAISE EXCEPTION 'Feedback not found, or you do not have permission to update it.';
    END IF;

    RETURN QUERY
    UPDATE feedback
    SET rating = p_rating,
        comment_text = p_comment_text,
        updated_at = CURRENT_TIMESTAMP
    WHERE feedback_id = p_feedback_id
      AND member_id = p_member_id
    RETURNING *;
END;
$$;


--
-- TOC entry 230 (class 1259 OID 91503)
-- Name: _prisma_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public._prisma_migrations (
    id character varying(36) NOT NULL,
    checksum character varying(64) NOT NULL,
    finished_at timestamp with time zone,
    migration_name character varying(255) NOT NULL,
    logs text,
    rolled_back_at timestamp with time zone,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    applied_steps_count integer DEFAULT 0 NOT NULL
);


--
-- TOC entry 232 (class 1259 OID 91513)
-- Name: cart; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cart (
    cart_id integer NOT NULL,
    member_id integer NOT NULL,
    created_at timestamp(6) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- TOC entry 231 (class 1259 OID 91512)
-- Name: cart_cart_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cart_cart_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5017 (class 0 OID 0)
-- Dependencies: 231
-- Name: cart_cart_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cart_cart_id_seq OWNED BY public.cart.cart_id;


--
-- TOC entry 234 (class 1259 OID 91521)
-- Name: cart_item; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cart_item (
    cart_item_id integer NOT NULL,
    cart_id integer NOT NULL,
    product_id integer NOT NULL,
    quantity integer NOT NULL,
    added_at timestamp(6) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- TOC entry 233 (class 1259 OID 91520)
-- Name: cart_item_cart_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cart_item_cart_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5018 (class 0 OID 0)
-- Dependencies: 233
-- Name: cart_item_cart_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cart_item_cart_item_id_seq OWNED BY public.cart_item.cart_item_id;


--
-- TOC entry 236 (class 1259 OID 91529)
-- Name: discount_rule; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.discount_rule (
    discount_rule_id integer NOT NULL,
    rule_type character varying(30) NOT NULL,
    product_id integer,
    min_quantity integer,
    min_cart_value numeric(10,2),
    max_order_value numeric(10,2),
    discount_type character varying(20) NOT NULL,
    discount_value numeric(10,2) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    description character varying(255)
);


--
-- TOC entry 235 (class 1259 OID 91528)
-- Name: discount_rule_discount_rule_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.discount_rule_discount_rule_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5019 (class 0 OID 0)
-- Dependencies: 235
-- Name: discount_rule_discount_rule_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.discount_rule_discount_rule_id_seq OWNED BY public.discount_rule.discount_rule_id;


--
-- TOC entry 226 (class 1259 OID 57711)
-- Name: feedback_feedback_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.feedback ALTER COLUMN feedback_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.feedback_feedback_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 217 (class 1259 OID 57641)
-- Name: member; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member (
    member_id integer NOT NULL,
    username character varying(50) NOT NULL,
    email character varying(100) NOT NULL,
    password_hash character varying(255) NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


--
-- TOC entry 218 (class 1259 OID 57647)
-- Name: member_member_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_member_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5020 (class 0 OID 0)
-- Dependencies: 218
-- Name: member_member_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_member_id_seq OWNED BY public.member.member_id;


--
-- TOC entry 219 (class 1259 OID 57648)
-- Name: member_role; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_role (
    member_id integer NOT NULL,
    role character varying(20) NOT NULL,
    CONSTRAINT member_role_role_check CHECK (((role)::text = ANY (ARRAY[('ADMIN'::character varying)::text, ('USER'::character varying)::text])))
);


--
-- TOC entry 220 (class 1259 OID 57652)
-- Name: product; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.product (
    product_id integer NOT NULL,
    name character varying(100) NOT NULL,
    description text,
    price numeric(10,2) NOT NULL,
    category character varying(50),
    is_available boolean DEFAULT true,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


--
-- TOC entry 221 (class 1259 OID 57659)
-- Name: product_product_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.product_product_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5021 (class 0 OID 0)
-- Dependencies: 221
-- Name: product_product_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.product_product_id_seq OWNED BY public.product.product_id;


--
-- TOC entry 228 (class 1259 OID 57739)
-- Name: response_response_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

ALTER TABLE public.response ALTER COLUMN response_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.response_response_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 222 (class 1259 OID 57660)
-- Name: sale_order; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sale_order (
    order_id integer NOT NULL,
    member_id integer,
    order_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    total_amount numeric(10,2) NOT NULL,
    status character varying(20) NOT NULL,
    delivery_address text,
    CONSTRAINT sale_order_status_check CHECK (((status)::text = ANY (ARRAY[('COMPLETED'::character varying)::text, ('CANCELLED'::character varying)::text, ('PACKING'::character varying)::text])))
);


--
-- TOC entry 223 (class 1259 OID 57667)
-- Name: sale_order_item; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sale_order_item (
    order_item_id integer NOT NULL,
    order_id integer,
    product_id integer,
    quantity integer NOT NULL,
    unit_price numeric(10,2) NOT NULL,
    subtotal numeric(10,2) NOT NULL,
    CONSTRAINT sale_order_item_quantity_check CHECK ((quantity > 0))
);


--
-- TOC entry 224 (class 1259 OID 57671)
-- Name: sale_order_item_order_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sale_order_item_order_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5022 (class 0 OID 0)
-- Dependencies: 224
-- Name: sale_order_item_order_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sale_order_item_order_item_id_seq OWNED BY public.sale_order_item.order_item_id;


--
-- TOC entry 225 (class 1259 OID 57672)
-- Name: sale_order_order_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sale_order_order_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 5023 (class 0 OID 0)
-- Dependencies: 225
-- Name: sale_order_order_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sale_order_order_id_seq OWNED BY public.sale_order.order_id;


--
-- TOC entry 4813 (class 2604 OID 91516)
-- Name: cart cart_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart ALTER COLUMN cart_id SET DEFAULT nextval('public.cart_cart_id_seq'::regclass);


--
-- TOC entry 4815 (class 2604 OID 91524)
-- Name: cart_item cart_item_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_item ALTER COLUMN cart_item_id SET DEFAULT nextval('public.cart_item_cart_item_id_seq'::regclass);


--
-- TOC entry 4817 (class 2604 OID 91532)
-- Name: discount_rule discount_rule_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount_rule ALTER COLUMN discount_rule_id SET DEFAULT nextval('public.discount_rule_discount_rule_id_seq'::regclass);


--
-- TOC entry 4800 (class 2604 OID 57673)
-- Name: member member_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member ALTER COLUMN member_id SET DEFAULT nextval('public.member_member_id_seq'::regclass);


--
-- TOC entry 4802 (class 2604 OID 57674)
-- Name: product product_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product ALTER COLUMN product_id SET DEFAULT nextval('public.product_product_id_seq'::regclass);


--
-- TOC entry 4805 (class 2604 OID 57675)
-- Name: sale_order order_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order ALTER COLUMN order_id SET DEFAULT nextval('public.sale_order_order_id_seq'::regclass);


--
-- TOC entry 4807 (class 2604 OID 57676)
-- Name: sale_order_item order_item_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item ALTER COLUMN order_item_id SET DEFAULT nextval('public.sale_order_item_order_item_id_seq'::regclass);


--
-- TOC entry 4844 (class 2606 OID 91511)
-- Name: _prisma_migrations _prisma_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public._prisma_migrations
    ADD CONSTRAINT _prisma_migrations_pkey PRIMARY KEY (id);


--
-- TOC entry 4849 (class 2606 OID 91527)
-- Name: cart_item cart_item_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_item
    ADD CONSTRAINT cart_item_pkey PRIMARY KEY (cart_item_id);


--
-- TOC entry 4847 (class 2606 OID 91519)
-- Name: cart cart_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart
    ADD CONSTRAINT cart_pkey PRIMARY KEY (cart_id);


--
-- TOC entry 4852 (class 2606 OID 91535)
-- Name: discount_rule discount_rule_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount_rule
    ADD CONSTRAINT discount_rule_pkey PRIMARY KEY (discount_rule_id);


--
-- TOC entry 4838 (class 2606 OID 57721)
-- Name: feedback feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT feedback_pkey PRIMARY KEY (feedback_id);


--
-- TOC entry 4824 (class 2606 OID 57678)
-- Name: member member_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_email_key UNIQUE (email);


--
-- TOC entry 4826 (class 2606 OID 57680)
-- Name: member member_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_pkey PRIMARY KEY (member_id);


--
-- TOC entry 4830 (class 2606 OID 57682)
-- Name: member_role member_role_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_role
    ADD CONSTRAINT member_role_pkey PRIMARY KEY (member_id, role);


--
-- TOC entry 4828 (class 2606 OID 57684)
-- Name: member member_username_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member
    ADD CONSTRAINT member_username_key UNIQUE (username);


--
-- TOC entry 4832 (class 2606 OID 57686)
-- Name: product product_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_pkey PRIMARY KEY (product_id);


--
-- TOC entry 4842 (class 2606 OID 57747)
-- Name: response response_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response
    ADD CONSTRAINT response_pkey PRIMARY KEY (response_id);


--
-- TOC entry 4836 (class 2606 OID 57688)
-- Name: sale_order_item sale_order_item_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT sale_order_item_pkey PRIMARY KEY (order_item_id);


--
-- TOC entry 4834 (class 2606 OID 57690)
-- Name: sale_order sale_order_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT sale_order_pkey PRIMARY KEY (order_id);


--
-- TOC entry 4840 (class 2606 OID 57723)
-- Name: feedback uq_feedback_per_order_item; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT uq_feedback_per_order_item UNIQUE (member_id, order_id, product_id);


--
-- TOC entry 4845 (class 1259 OID 91536)
-- Name: cart_member_id_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX cart_member_id_key ON public.cart USING btree (member_id);


--
-- TOC entry 4850 (class 1259 OID 91537)
-- Name: uq_cart_product; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_cart_product ON public.cart_item USING btree (cart_id, product_id);


--
-- TOC entry 4864 (class 2606 OID 91543)
-- Name: cart_item cart_item_cart_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_item
    ADD CONSTRAINT cart_item_cart_id_fkey FOREIGN KEY (cart_id) REFERENCES public.cart(cart_id) ON DELETE CASCADE;


--
-- TOC entry 4865 (class 2606 OID 91548)
-- Name: cart_item cart_item_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart_item
    ADD CONSTRAINT cart_item_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(product_id) ON DELETE CASCADE;


--
-- TOC entry 4863 (class 2606 OID 91538)
-- Name: cart cart_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cart
    ADD CONSTRAINT cart_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id) ON DELETE CASCADE;


--
-- TOC entry 4866 (class 2606 OID 91553)
-- Name: discount_rule discount_rule_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.discount_rule
    ADD CONSTRAINT discount_rule_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(product_id) ON DELETE CASCADE;


--
-- TOC entry 4857 (class 2606 OID 57724)
-- Name: feedback feedback_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT feedback_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id);


--
-- TOC entry 4858 (class 2606 OID 57729)
-- Name: feedback feedback_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT feedback_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.sale_order(order_id);


--
-- TOC entry 4859 (class 2606 OID 57734)
-- Name: feedback feedback_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.feedback
    ADD CONSTRAINT feedback_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(product_id);


--
-- TOC entry 4853 (class 2606 OID 57691)
-- Name: member_role member_role_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_role
    ADD CONSTRAINT member_role_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id);


--
-- TOC entry 4860 (class 2606 OID 57748)
-- Name: response response_feedback_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response
    ADD CONSTRAINT response_feedback_id_fkey FOREIGN KEY (feedback_id) REFERENCES public.feedback(feedback_id) ON DELETE CASCADE;


--
-- TOC entry 4861 (class 2606 OID 57753)
-- Name: response response_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response
    ADD CONSTRAINT response_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id);


--
-- TOC entry 4862 (class 2606 OID 65836)
-- Name: response response_parent_response_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.response
    ADD CONSTRAINT response_parent_response_id_fkey FOREIGN KEY (parent_response_id) REFERENCES public.response(response_id) ON DELETE CASCADE;


--
-- TOC entry 4855 (class 2606 OID 57696)
-- Name: sale_order_item sale_order_item_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT sale_order_item_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.sale_order(order_id);


--
-- TOC entry 4856 (class 2606 OID 57701)
-- Name: sale_order_item sale_order_item_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order_item
    ADD CONSTRAINT sale_order_item_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(product_id);


--
-- TOC entry 4854 (class 2606 OID 57706)
-- Name: sale_order sale_order_member_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sale_order
    ADD CONSTRAINT sale_order_member_id_fkey FOREIGN KEY (member_id) REFERENCES public.member(member_id);


-- Completed on 2026-08-14 15:35:59

--
-- PostgreSQL database dump complete
--

\unrestrict zvwe9Q5GKFZN3t3JE2xav51qbsv4kxttrAHfCb1nsvsVuKaREhcxMKk9iyHDn1i

