SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: swedish; Type: COLLATION; Schema: public; Owner: -
--

CREATE COLLATION public.swedish (provider = icu, locale = 'sv-SE');


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: action_text_rich_texts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.action_text_rich_texts (
    id bigint NOT NULL,
    name character varying NOT NULL,
    body text,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: action_text_rich_texts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.action_text_rich_texts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: action_text_rich_texts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.action_text_rich_texts_id_seq OWNED BY public.action_text_rich_texts.id;


--
-- Name: active_storage_attachments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_attachments (
    id bigint NOT NULL,
    name character varying NOT NULL,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    blob_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_attachments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_attachments_id_seq OWNED BY public.active_storage_attachments.id;


--
-- Name: active_storage_blobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_blobs (
    id bigint NOT NULL,
    key character varying NOT NULL,
    filename character varying NOT NULL,
    content_type character varying,
    metadata text,
    service_name character varying NOT NULL,
    byte_size bigint NOT NULL,
    checksum character varying,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_blobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_blobs_id_seq OWNED BY public.active_storage_blobs.id;


--
-- Name: active_storage_variant_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_variant_records (
    id bigint NOT NULL,
    blob_id bigint NOT NULL,
    variation_digest character varying NOT NULL
);


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_variant_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_variant_records_id_seq OWNED BY public.active_storage_variant_records.id;


--
-- Name: app_permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.app_permissions (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    app_name character varying NOT NULL,
    can_create boolean DEFAULT false NOT NULL,
    can_update boolean DEFAULT false NOT NULL,
    can_delete boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: app_permissions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.app_permissions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: app_permissions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.app_permissions_id_seq OWNED BY public.app_permissions.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: blog_categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.blog_categories (
    id bigint NOT NULL,
    name character varying NOT NULL,
    description text NOT NULL,
    icon character varying NOT NULL,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: blog_categories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.blog_categories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: blog_categories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.blog_categories_id_seq OWNED BY public.blog_categories.id;


--
-- Name: blog_post_authors; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.blog_post_authors (
    id bigint NOT NULL,
    blog_post_id bigint NOT NULL,
    user_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: blog_post_authors_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.blog_post_authors_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: blog_post_authors_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.blog_post_authors_id_seq OWNED BY public.blog_post_authors.id;


--
-- Name: blog_posts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.blog_posts (
    id bigint NOT NULL,
    title character varying NOT NULL,
    body text,
    format character varying DEFAULT 'formatted'::character varying NOT NULL,
    subject character varying,
    topic character varying,
    slug character varying,
    published_at timestamp(6) without time zone,
    deleted_at timestamp(6) without time zone,
    comments_count integer DEFAULT 0 NOT NULL,
    user_id bigint NOT NULL,
    blog_category_id bigint NOT NULL,
    classification character varying DEFAULT 'contacts'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: blog_posts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.blog_posts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: blog_posts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.blog_posts_id_seq OWNED BY public.blog_posts.id;


--
-- Name: comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.comments (
    id bigint NOT NULL,
    commentable_id bigint NOT NULL,
    user_id bigint NOT NULL,
    parent_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    commentable_type character varying NOT NULL
);


--
-- Name: comments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.comments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: comments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.comments_id_seq OWNED BY public.comments.id;


--
-- Name: contacts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contacts (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    contact_id bigint NOT NULL,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: contacts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.contacts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: contacts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.contacts_id_seq OWNED BY public.contacts.id;


--
-- Name: cuisines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cuisines (
    id bigint NOT NULL,
    name character varying NOT NULL,
    description text NOT NULL,
    flag character varying NOT NULL,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: cuisines_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cuisines_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cuisines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cuisines_id_seq OWNED BY public.cuisines.id;


--
-- Name: dossier_achievement_skills; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_achievement_skills (
    id bigint NOT NULL,
    achievement_id bigint NOT NULL,
    skill_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_achievement_skills_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_achievement_skills_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_achievement_skills_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_achievement_skills_id_seq OWNED BY public.dossier_achievement_skills.id;


--
-- Name: dossier_achievements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_achievements (
    id bigint NOT NULL,
    assignment_id bigint NOT NULL,
    user_id bigint NOT NULL,
    text text NOT NULL,
    impact character varying,
    importance integer DEFAULT 3 NOT NULL,
    "position" integer NOT NULL,
    classification character varying DEFAULT 'restricted'::character varying NOT NULL,
    deleted_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    situation text,
    task text
);


--
-- Name: dossier_achievements_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_achievements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_achievements_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_achievements_id_seq OWNED BY public.dossier_achievements.id;


--
-- Name: dossier_assignment_partners; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_assignment_partners (
    id bigint NOT NULL,
    assignment_id bigint NOT NULL,
    organisation_id bigint NOT NULL,
    kind character varying NOT NULL,
    scope text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_assignment_partners_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_assignment_partners_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_assignment_partners_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_assignment_partners_id_seq OWNED BY public.dossier_assignment_partners.id;


--
-- Name: dossier_assignment_skills; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_assignment_skills (
    id bigint NOT NULL,
    assignment_id bigint NOT NULL,
    skill_id bigint NOT NULL,
    stack_slot character varying,
    "primary" boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_assignment_skills_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_assignment_skills_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_assignment_skills_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_assignment_skills_id_seq OWNED BY public.dossier_assignment_skills.id;


--
-- Name: dossier_assignments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_assignments (
    id bigint NOT NULL,
    engagement_id bigint NOT NULL,
    user_id bigint NOT NULL,
    client_id bigint NOT NULL,
    role_id bigint,
    location_id bigint,
    remote boolean DEFAULT false NOT NULL,
    start_on date NOT NULL,
    start_precision character varying DEFAULT 'month'::character varying NOT NULL,
    end_on date,
    end_precision character varying DEFAULT 'month'::character varying NOT NULL,
    summary text,
    classification character varying DEFAULT 'restricted'::character varying NOT NULL,
    "position" integer NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    operating_systems_na boolean DEFAULT false NOT NULL,
    methodologies_na boolean DEFAULT false NOT NULL,
    test_tools_na boolean DEFAULT false NOT NULL,
    other_tools_na boolean DEFAULT false NOT NULL,
    protocols_na boolean DEFAULT false NOT NULL,
    project character varying,
    systems_under_test_na boolean DEFAULT false NOT NULL,
    deleted_at timestamp(6) without time zone
);


--
-- Name: dossier_assignments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_assignments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_assignments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_assignments_id_seq OWNED BY public.dossier_assignments.id;


--
-- Name: dossier_colleagues; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_colleagues (
    id bigint NOT NULL,
    assignment_id bigint NOT NULL,
    "position" character varying,
    comment text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    person_id bigint NOT NULL
);


--
-- Name: dossier_colleagues_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_colleagues_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_colleagues_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_colleagues_id_seq OWNED BY public.dossier_colleagues.id;


--
-- Name: dossier_contribution_skills; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_contribution_skills (
    id bigint NOT NULL,
    contribution_id bigint NOT NULL,
    skill_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_contribution_skills_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_contribution_skills_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_contribution_skills_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_contribution_skills_id_seq OWNED BY public.dossier_contribution_skills.id;


--
-- Name: dossier_contributions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_contributions (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    kind character varying DEFAULT 'talk'::character varying NOT NULL,
    title character varying NOT NULL,
    event_id bigint,
    start_on date,
    start_precision character varying DEFAULT 'month'::character varying NOT NULL,
    end_on date,
    end_precision character varying DEFAULT 'month'::character varying NOT NULL,
    location character varying,
    url character varying,
    presented_as character varying,
    description text,
    engagement_id bigint,
    classification character varying DEFAULT 'restricted'::character varying NOT NULL,
    deleted_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_contributions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_contributions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_contributions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_contributions_id_seq OWNED BY public.dossier_contributions.id;


--
-- Name: dossier_credential_skills; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_credential_skills (
    id bigint NOT NULL,
    credential_id bigint NOT NULL,
    skill_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_credential_skills_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_credential_skills_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_credential_skills_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_credential_skills_id_seq OWNED BY public.dossier_credential_skills.id;


--
-- Name: dossier_credential_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_credential_types (
    id bigint NOT NULL,
    name character varying NOT NULL,
    description text,
    "position" integer DEFAULT 0 NOT NULL,
    training boolean DEFAULT false NOT NULL,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_credential_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_credential_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_credential_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_credential_types_id_seq OWNED BY public.dossier_credential_types.id;


--
-- Name: dossier_credentials; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_credentials (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    title character varying NOT NULL,
    provider_id bigint,
    engagement_id bigint,
    assignment_id bigint,
    start_on date,
    start_precision character varying DEFAULT 'month'::character varying NOT NULL,
    end_on date,
    end_precision character varying DEFAULT 'month'::character varying NOT NULL,
    hours numeric(6,1),
    description text,
    classification character varying DEFAULT 'restricted'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    credential_type_id bigint NOT NULL,
    expires_on date,
    expires_precision character varying DEFAULT 'month'::character varying NOT NULL,
    certificate_number character varying,
    verification_url character varying,
    status character varying NOT NULL
);


--
-- Name: dossier_credentials_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_credentials_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_credentials_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_credentials_id_seq OWNED BY public.dossier_credentials.id;


--
-- Name: dossier_cv_variant_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_cv_variant_items (
    id bigint NOT NULL,
    cv_variant_id bigint NOT NULL,
    item_type character varying NOT NULL,
    item_id bigint NOT NULL,
    included boolean NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_cv_variant_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_cv_variant_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_cv_variant_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_cv_variant_items_id_seq OWNED BY public.dossier_cv_variant_items.id;


--
-- Name: dossier_cv_variants; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_cv_variants (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    name character varying NOT NULL,
    target_company character varying,
    target_role character varying,
    job_description text,
    voice character varying DEFAULT 'first_person'::character varying NOT NULL,
    style character varying DEFAULT 'classic'::character varying NOT NULL,
    summary_override text,
    show_tech_stack boolean DEFAULT false NOT NULL,
    min_importance integer DEFAULT 3 NOT NULL,
    based_on_id bigint,
    classification character varying DEFAULT 'restricted'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_cv_variants_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_cv_variants_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_cv_variants_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_cv_variants_id_seq OWNED BY public.dossier_cv_variants.id;


--
-- Name: dossier_employment_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_employment_types (
    id bigint NOT NULL,
    name character varying NOT NULL,
    description text,
    permanent boolean DEFAULT false NOT NULL,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    personal boolean DEFAULT false NOT NULL,
    career_break boolean DEFAULT false NOT NULL
);


--
-- Name: dossier_employment_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_employment_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_employment_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_employment_types_id_seq OWNED BY public.dossier_employment_types.id;


--
-- Name: dossier_engagement_colleagues; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_engagement_colleagues (
    id bigint NOT NULL,
    engagement_id bigint NOT NULL,
    person_id bigint NOT NULL,
    "position" character varying,
    comment text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_engagement_colleagues_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_engagement_colleagues_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_engagement_colleagues_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_engagement_colleagues_id_seq OWNED BY public.dossier_engagement_colleagues.id;


--
-- Name: dossier_engagements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_engagements (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    employer_id bigint,
    employment_type_id bigint NOT NULL,
    position_title character varying NOT NULL,
    start_on date NOT NULL,
    start_precision character varying DEFAULT 'month'::character varying NOT NULL,
    end_on date,
    end_precision character varying DEFAULT 'month'::character varying NOT NULL,
    summary text,
    classification character varying DEFAULT 'restricted'::character varying NOT NULL,
    deleted_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_engagements_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_engagements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_engagements_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_engagements_id_seq OWNED BY public.dossier_engagements.id;


--
-- Name: dossier_industries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_industries (
    id bigint NOT NULL,
    name character varying NOT NULL,
    description text,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_industries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_industries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_industries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_industries_id_seq OWNED BY public.dossier_industries.id;


--
-- Name: dossier_locations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_locations (
    id bigint NOT NULL,
    city character varying NOT NULL,
    country character varying NOT NULL,
    description text,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_locations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_locations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_locations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_locations_id_seq OWNED BY public.dossier_locations.id;


--
-- Name: dossier_organisations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_organisations (
    id bigint NOT NULL,
    name character varying NOT NULL,
    abbreviation character varying,
    industry_id bigint,
    website_url character varying,
    description text,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_organisations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_organisations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_organisations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_organisations_id_seq OWNED BY public.dossier_organisations.id;


--
-- Name: dossier_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_profiles (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    display_name character varying NOT NULL,
    headline character varying,
    location_id bigint,
    email character varying,
    phone character varying,
    website_url character varying,
    linkedin_url character varying,
    github_url character varying,
    summary text,
    summary_first_person text,
    summary_third_person text,
    third_person_name character varying,
    pronouns character varying DEFAULT 'they'::character varying NOT NULL,
    classification character varying DEFAULT 'restricted'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_profiles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_profiles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_profiles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_profiles_id_seq OWNED BY public.dossier_profiles.id;


--
-- Name: dossier_roles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_roles (
    id bigint NOT NULL,
    name character varying NOT NULL,
    description text,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: dossier_roles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_roles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_roles_id_seq OWNED BY public.dossier_roles.id;


--
-- Name: dossier_skill_categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_skill_categories (
    id bigint NOT NULL,
    name character varying NOT NULL,
    description text,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    parent_id bigint,
    "position" integer,
    soft boolean DEFAULT false NOT NULL
);


--
-- Name: dossier_skill_categories_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_skill_categories_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_skill_categories_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_skill_categories_id_seq OWNED BY public.dossier_skill_categories.id;


--
-- Name: dossier_skills; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_skills (
    id bigint NOT NULL,
    name character varying NOT NULL,
    skill_category_id bigint NOT NULL,
    aliases character varying[] DEFAULT '{}'::character varying[] NOT NULL,
    description text,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    parent_id bigint,
    vendor_id bigint,
    show_vendor_in_name boolean DEFAULT false NOT NULL
);


--
-- Name: dossier_skills_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_skills_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_skills_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_skills_id_seq OWNED BY public.dossier_skills.id;


--
-- Name: dossier_staff_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dossier_staff_members (
    id bigint NOT NULL,
    assignment_partner_id bigint NOT NULL,
    "position" character varying,
    comment text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    person_id bigint NOT NULL
);


--
-- Name: dossier_staff_members_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.dossier_staff_members_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: dossier_staff_members_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.dossier_staff_members_id_seq OWNED BY public.dossier_staff_members.id;


--
-- Name: event_mutes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_mutes (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    event_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: event_mutes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.event_mutes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: event_mutes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.event_mutes_id_seq OWNED BY public.event_mutes.id;


--
-- Name: event_people; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_people (
    id bigint NOT NULL,
    event_id integer NOT NULL,
    person_id integer NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: event_people_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.event_people_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: event_people_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.event_people_id_seq OWNED BY public.event_people.id;


--
-- Name: event_type_mutes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_type_mutes (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    event_type_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: event_type_mutes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.event_type_mutes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: event_type_mutes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.event_type_mutes_id_seq OWNED BY public.event_type_mutes.id;


--
-- Name: event_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.event_types (
    id bigint NOT NULL,
    name character varying NOT NULL,
    description text NOT NULL,
    icon character varying NOT NULL,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: event_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.event_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: event_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.event_types_id_seq OWNED BY public.event_types.id;


--
-- Name: events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.events (
    id bigint NOT NULL,
    title character varying NOT NULL,
    description text,
    day integer NOT NULL,
    month integer NOT NULL,
    year integer,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    event_type_id integer NOT NULL,
    user_id bigint NOT NULL,
    classification character varying DEFAULT 'contacts'::character varying NOT NULL,
    updater_id bigint
);


--
-- Name: events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.events_id_seq OWNED BY public.events.id;


--
-- Name: food_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.food_types (
    id bigint NOT NULL,
    name character varying NOT NULL,
    description text NOT NULL,
    icon character varying NOT NULL,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: food_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.food_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: food_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.food_types_id_seq OWNED BY public.food_types.id;


--
-- Name: friendly_id_slugs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.friendly_id_slugs (
    id bigint NOT NULL,
    slug character varying NOT NULL,
    sluggable_id integer NOT NULL,
    sluggable_type character varying(50),
    scope character varying,
    created_at timestamp(6) without time zone
);


--
-- Name: friendly_id_slugs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.friendly_id_slugs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: friendly_id_slugs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.friendly_id_slugs_id_seq OWNED BY public.friendly_id_slugs.id;


--
-- Name: guide_pages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.guide_pages (
    id bigint NOT NULL,
    title character varying NOT NULL,
    app_section character varying NOT NULL,
    body text NOT NULL,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    supports_guest boolean DEFAULT false NOT NULL,
    supports_user boolean DEFAULT false NOT NULL,
    supports_content_creator boolean DEFAULT false NOT NULL,
    "position" integer
);


--
-- Name: guide_pages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.guide_pages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: guide_pages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.guide_pages_id_seq OWNED BY public.guide_pages.id;


--
-- Name: ingredient_sections; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingredient_sections (
    id bigint NOT NULL,
    recipe_id bigint NOT NULL,
    heading character varying,
    "position" integer NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: ingredient_sections_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ingredient_sections_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ingredient_sections_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ingredient_sections_id_seq OWNED BY public.ingredient_sections.id;


--
-- Name: ingredients; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ingredients (
    id bigint NOT NULL,
    ingredient_section_id bigint NOT NULL,
    quantity character varying NOT NULL,
    measurement character varying,
    name character varying NOT NULL,
    comment text,
    "position" integer NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: ingredients_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ingredients_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ingredients_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ingredients_id_seq OWNED BY public.ingredients.id;


--
-- Name: languages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.languages (
    id bigint NOT NULL,
    name character varying NOT NULL,
    code character varying NOT NULL,
    flag character varying NOT NULL,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: languages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.languages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: languages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.languages_id_seq OWNED BY public.languages.id;


--
-- Name: likes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.likes (
    id bigint NOT NULL,
    likeable_id bigint NOT NULL,
    user_id bigint NOT NULL,
    face character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    likeable_type character varying NOT NULL
);


--
-- Name: likes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.likes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: likes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.likes_id_seq OWNED BY public.likes.id;


--
-- Name: people; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.people (
    id bigint NOT NULL,
    first_name character varying NOT NULL COLLATE public.swedish,
    middle_name character varying,
    last_name character varying COLLATE public.swedish,
    description text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    slug character varying,
    user_id bigint NOT NULL,
    classification character varying DEFAULT 'contacts'::character varying NOT NULL,
    updater_id bigint,
    work_email character varying
);


--
-- Name: people_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.people_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: people_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.people_id_seq OWNED BY public.people.id;


--
-- Name: person_mutes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.person_mutes (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    person_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: person_mutes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.person_mutes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: person_mutes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.person_mutes_id_seq OWNED BY public.person_mutes.id;


--
-- Name: person_social_media_accounts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.person_social_media_accounts (
    id bigint NOT NULL,
    person_id bigint NOT NULL,
    social_media_platform_id bigint NOT NULL,
    username character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: person_social_media_accounts_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.person_social_media_accounts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: person_social_media_accounts_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.person_social_media_accounts_id_seq OWNED BY public.person_social_media_accounts.id;


--
-- Name: recipe_cuisines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.recipe_cuisines (
    id bigint NOT NULL,
    recipe_id bigint NOT NULL,
    cuisine_id bigint NOT NULL,
    "position" integer NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: recipe_cuisines_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.recipe_cuisines_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: recipe_cuisines_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.recipe_cuisines_id_seq OWNED BY public.recipe_cuisines.id;


--
-- Name: recipe_food_types; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.recipe_food_types (
    id bigint NOT NULL,
    recipe_id bigint NOT NULL,
    food_type_id bigint NOT NULL,
    "position" integer NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: recipe_food_types_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.recipe_food_types_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: recipe_food_types_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.recipe_food_types_id_seq OWNED BY public.recipe_food_types.id;


--
-- Name: recipes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.recipes (
    id bigint NOT NULL,
    title character varying NOT NULL,
    description text,
    body text,
    format character varying DEFAULT 'formatted'::character varying NOT NULL,
    serves integer,
    makes integer,
    cook_time character varying,
    classification character varying DEFAULT 'contacts'::character varying NOT NULL,
    slug character varying,
    published_at timestamp(6) without time zone,
    deleted_at timestamp(6) without time zone,
    comments_count integer DEFAULT 0 NOT NULL,
    user_id bigint NOT NULL,
    language_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: recipes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.recipes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: recipes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.recipes_id_seq OWNED BY public.recipes.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessions (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    ip_address character varying,
    user_agent character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    left_nav_visible boolean DEFAULT true NOT NULL,
    left_nav_section character varying,
    collapsed_nav_sections character varying[] DEFAULT '{}'::character varying[] NOT NULL
);


--
-- Name: sessions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.sessions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: sessions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.sessions_id_seq OWNED BY public.sessions.id;


--
-- Name: snags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.snags (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    summary character varying NOT NULL,
    app character varying NOT NULL,
    page_url character varying,
    kind character varying DEFAULT 'bug'::character varying NOT NULL,
    status character varying DEFAULT 'new'::character varying NOT NULL,
    priority character varying DEFAULT 'medium'::character varying NOT NULL,
    source character varying DEFAULT 'user'::character varying NOT NULL,
    fixed_in character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    comments_count integer DEFAULT 0 NOT NULL,
    todo_key character varying
);


--
-- Name: snags_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.snags_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: snags_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.snags_id_seq OWNED BY public.snags.id;


--
-- Name: social_media_platforms; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.social_media_platforms (
    id bigint NOT NULL,
    name character varying NOT NULL,
    url character varying NOT NULL,
    description text,
    slug character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: social_media_platforms_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.social_media_platforms_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: social_media_platforms_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.social_media_platforms_id_seq OWNED BY public.social_media_platforms.id;


--
-- Name: solid_cable_messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_cable_messages (
    id bigint NOT NULL,
    channel bytea NOT NULL,
    payload bytea NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    channel_hash bigint NOT NULL
);


--
-- Name: solid_cable_messages_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_cable_messages_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_cable_messages_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_cable_messages_id_seq OWNED BY public.solid_cable_messages.id;


--
-- Name: solid_cache_entries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_cache_entries (
    id bigint NOT NULL,
    key bytea NOT NULL,
    value bytea NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    key_hash bigint NOT NULL,
    byte_size integer NOT NULL
);


--
-- Name: solid_cache_entries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_cache_entries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_cache_entries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_cache_entries_id_seq OWNED BY public.solid_cache_entries.id;


--
-- Name: solid_queue_batch_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_batch_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    batch_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_batch_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_batch_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_batch_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_batch_executions_id_seq OWNED BY public.solid_queue_batch_executions.id;


--
-- Name: solid_queue_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_batches (
    id bigint NOT NULL,
    active_job_batch_id character varying,
    description character varying,
    on_finish text,
    on_success text,
    on_failure text,
    metadata text,
    total_jobs integer DEFAULT 0 NOT NULL,
    completed_jobs integer DEFAULT 0 NOT NULL,
    failed_jobs integer DEFAULT 0 NOT NULL,
    enqueued_at timestamp(6) without time zone,
    finished_at timestamp(6) without time zone,
    failed_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_batches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_batches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_batches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_batches_id_seq OWNED BY public.solid_queue_batches.id;


--
-- Name: solid_queue_blocked_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_blocked_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    queue_name character varying NOT NULL,
    priority integer DEFAULT 0 NOT NULL,
    concurrency_key character varying NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_blocked_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_blocked_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_blocked_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_blocked_executions_id_seq OWNED BY public.solid_queue_blocked_executions.id;


--
-- Name: solid_queue_claimed_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_claimed_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    process_id bigint,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_claimed_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_claimed_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_claimed_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_claimed_executions_id_seq OWNED BY public.solid_queue_claimed_executions.id;


--
-- Name: solid_queue_failed_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_failed_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    error text,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_failed_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_failed_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_failed_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_failed_executions_id_seq OWNED BY public.solid_queue_failed_executions.id;


--
-- Name: solid_queue_jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_jobs (
    id bigint NOT NULL,
    queue_name character varying NOT NULL,
    class_name character varying NOT NULL,
    arguments text,
    priority integer DEFAULT 0 NOT NULL,
    active_job_id character varying,
    scheduled_at timestamp(6) without time zone,
    finished_at timestamp(6) without time zone,
    concurrency_key character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    batch_id bigint
);


--
-- Name: solid_queue_jobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_jobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_jobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_jobs_id_seq OWNED BY public.solid_queue_jobs.id;


--
-- Name: solid_queue_pauses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_pauses (
    id bigint NOT NULL,
    queue_name character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_pauses_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_pauses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_pauses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_pauses_id_seq OWNED BY public.solid_queue_pauses.id;


--
-- Name: solid_queue_processes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_processes (
    id bigint NOT NULL,
    kind character varying NOT NULL,
    last_heartbeat_at timestamp(6) without time zone NOT NULL,
    supervisor_id bigint,
    pid integer NOT NULL,
    hostname character varying,
    metadata text,
    created_at timestamp(6) without time zone NOT NULL,
    name character varying NOT NULL
);


--
-- Name: solid_queue_processes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_processes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_processes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_processes_id_seq OWNED BY public.solid_queue_processes.id;


--
-- Name: solid_queue_ready_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_ready_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    queue_name character varying NOT NULL,
    priority integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_ready_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_ready_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_ready_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_ready_executions_id_seq OWNED BY public.solid_queue_ready_executions.id;


--
-- Name: solid_queue_recurring_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_recurring_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    task_key character varying NOT NULL,
    run_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_recurring_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_recurring_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_recurring_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_recurring_executions_id_seq OWNED BY public.solid_queue_recurring_executions.id;


--
-- Name: solid_queue_recurring_tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_recurring_tasks (
    id bigint NOT NULL,
    key character varying NOT NULL,
    schedule character varying NOT NULL,
    command character varying(2048),
    class_name character varying,
    arguments text,
    queue_name character varying,
    priority integer DEFAULT 0,
    static boolean DEFAULT true NOT NULL,
    description text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_recurring_tasks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_recurring_tasks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_recurring_tasks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_recurring_tasks_id_seq OWNED BY public.solid_queue_recurring_tasks.id;


--
-- Name: solid_queue_scheduled_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_scheduled_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    queue_name character varying NOT NULL,
    priority integer DEFAULT 0 NOT NULL,
    scheduled_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_scheduled_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_scheduled_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_scheduled_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_scheduled_executions_id_seq OWNED BY public.solid_queue_scheduled_executions.id;


--
-- Name: solid_queue_semaphores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_semaphores (
    id bigint NOT NULL,
    key character varying NOT NULL,
    value integer DEFAULT 1 NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_semaphores_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_semaphores_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_semaphores_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_semaphores_id_seq OWNED BY public.solid_queue_semaphores.id;


--
-- Name: user_app_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_app_settings (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    app_name character varying NOT NULL,
    start_page character varying,
    default_classification character varying DEFAULT 'restricted'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    default_language_id bigint,
    timeline_professional boolean DEFAULT true NOT NULL,
    timeline_personal boolean DEFAULT true NOT NULL,
    timeline_hide_gaps boolean DEFAULT false NOT NULL
);


--
-- Name: user_app_settings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.user_app_settings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: user_app_settings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.user_app_settings_id_seq OWNED BY public.user_app_settings.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    email_address character varying NOT NULL,
    password_digest character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    role character varying DEFAULT 'app_user'::character varying NOT NULL,
    first_name character varying DEFAULT ''::character varying NOT NULL COLLATE public.swedish,
    last_name character varying DEFAULT ''::character varying NOT NULL COLLATE public.swedish,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    message_to_admin text,
    email_verified_at timestamp(6) without time zone,
    start_page character varying DEFAULT 'home'::character varying NOT NULL,
    default_classifications character varying[] DEFAULT '{unrestricted,contacts,restricted}'::character varying[] NOT NULL
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: action_text_rich_texts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_text_rich_texts ALTER COLUMN id SET DEFAULT nextval('public.action_text_rich_texts_id_seq'::regclass);


--
-- Name: active_storage_attachments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN id SET DEFAULT nextval('public.active_storage_attachments_id_seq'::regclass);


--
-- Name: active_storage_blobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN id SET DEFAULT nextval('public.active_storage_blobs_id_seq'::regclass);


--
-- Name: active_storage_variant_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN id SET DEFAULT nextval('public.active_storage_variant_records_id_seq'::regclass);


--
-- Name: app_permissions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_permissions ALTER COLUMN id SET DEFAULT nextval('public.app_permissions_id_seq'::regclass);


--
-- Name: blog_categories id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_categories ALTER COLUMN id SET DEFAULT nextval('public.blog_categories_id_seq'::regclass);


--
-- Name: blog_post_authors id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_post_authors ALTER COLUMN id SET DEFAULT nextval('public.blog_post_authors_id_seq'::regclass);


--
-- Name: blog_posts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_posts ALTER COLUMN id SET DEFAULT nextval('public.blog_posts_id_seq'::regclass);


--
-- Name: comments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments ALTER COLUMN id SET DEFAULT nextval('public.comments_id_seq'::regclass);


--
-- Name: contacts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts ALTER COLUMN id SET DEFAULT nextval('public.contacts_id_seq'::regclass);


--
-- Name: cuisines id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cuisines ALTER COLUMN id SET DEFAULT nextval('public.cuisines_id_seq'::regclass);


--
-- Name: dossier_achievement_skills id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_achievement_skills ALTER COLUMN id SET DEFAULT nextval('public.dossier_achievement_skills_id_seq'::regclass);


--
-- Name: dossier_achievements id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_achievements ALTER COLUMN id SET DEFAULT nextval('public.dossier_achievements_id_seq'::regclass);


--
-- Name: dossier_assignment_partners id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignment_partners ALTER COLUMN id SET DEFAULT nextval('public.dossier_assignment_partners_id_seq'::regclass);


--
-- Name: dossier_assignment_skills id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignment_skills ALTER COLUMN id SET DEFAULT nextval('public.dossier_assignment_skills_id_seq'::regclass);


--
-- Name: dossier_assignments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignments ALTER COLUMN id SET DEFAULT nextval('public.dossier_assignments_id_seq'::regclass);


--
-- Name: dossier_colleagues id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_colleagues ALTER COLUMN id SET DEFAULT nextval('public.dossier_colleagues_id_seq'::regclass);


--
-- Name: dossier_contribution_skills id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_contribution_skills ALTER COLUMN id SET DEFAULT nextval('public.dossier_contribution_skills_id_seq'::regclass);


--
-- Name: dossier_contributions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_contributions ALTER COLUMN id SET DEFAULT nextval('public.dossier_contributions_id_seq'::regclass);


--
-- Name: dossier_credential_skills id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credential_skills ALTER COLUMN id SET DEFAULT nextval('public.dossier_credential_skills_id_seq'::regclass);


--
-- Name: dossier_credential_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credential_types ALTER COLUMN id SET DEFAULT nextval('public.dossier_credential_types_id_seq'::regclass);


--
-- Name: dossier_credentials id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credentials ALTER COLUMN id SET DEFAULT nextval('public.dossier_credentials_id_seq'::regclass);


--
-- Name: dossier_cv_variant_items id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_cv_variant_items ALTER COLUMN id SET DEFAULT nextval('public.dossier_cv_variant_items_id_seq'::regclass);


--
-- Name: dossier_cv_variants id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_cv_variants ALTER COLUMN id SET DEFAULT nextval('public.dossier_cv_variants_id_seq'::regclass);


--
-- Name: dossier_employment_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_employment_types ALTER COLUMN id SET DEFAULT nextval('public.dossier_employment_types_id_seq'::regclass);


--
-- Name: dossier_engagement_colleagues id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_engagement_colleagues ALTER COLUMN id SET DEFAULT nextval('public.dossier_engagement_colleagues_id_seq'::regclass);


--
-- Name: dossier_engagements id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_engagements ALTER COLUMN id SET DEFAULT nextval('public.dossier_engagements_id_seq'::regclass);


--
-- Name: dossier_industries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_industries ALTER COLUMN id SET DEFAULT nextval('public.dossier_industries_id_seq'::regclass);


--
-- Name: dossier_locations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_locations ALTER COLUMN id SET DEFAULT nextval('public.dossier_locations_id_seq'::regclass);


--
-- Name: dossier_organisations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_organisations ALTER COLUMN id SET DEFAULT nextval('public.dossier_organisations_id_seq'::regclass);


--
-- Name: dossier_profiles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_profiles ALTER COLUMN id SET DEFAULT nextval('public.dossier_profiles_id_seq'::regclass);


--
-- Name: dossier_roles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_roles ALTER COLUMN id SET DEFAULT nextval('public.dossier_roles_id_seq'::regclass);


--
-- Name: dossier_skill_categories id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_skill_categories ALTER COLUMN id SET DEFAULT nextval('public.dossier_skill_categories_id_seq'::regclass);


--
-- Name: dossier_skills id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_skills ALTER COLUMN id SET DEFAULT nextval('public.dossier_skills_id_seq'::regclass);


--
-- Name: dossier_staff_members id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_staff_members ALTER COLUMN id SET DEFAULT nextval('public.dossier_staff_members_id_seq'::regclass);


--
-- Name: event_mutes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_mutes ALTER COLUMN id SET DEFAULT nextval('public.event_mutes_id_seq'::regclass);


--
-- Name: event_people id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_people ALTER COLUMN id SET DEFAULT nextval('public.event_people_id_seq'::regclass);


--
-- Name: event_type_mutes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_type_mutes ALTER COLUMN id SET DEFAULT nextval('public.event_type_mutes_id_seq'::regclass);


--
-- Name: event_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_types ALTER COLUMN id SET DEFAULT nextval('public.event_types_id_seq'::regclass);


--
-- Name: events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events ALTER COLUMN id SET DEFAULT nextval('public.events_id_seq'::regclass);


--
-- Name: food_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.food_types ALTER COLUMN id SET DEFAULT nextval('public.food_types_id_seq'::regclass);


--
-- Name: friendly_id_slugs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.friendly_id_slugs ALTER COLUMN id SET DEFAULT nextval('public.friendly_id_slugs_id_seq'::regclass);


--
-- Name: guide_pages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guide_pages ALTER COLUMN id SET DEFAULT nextval('public.guide_pages_id_seq'::regclass);


--
-- Name: ingredient_sections id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingredient_sections ALTER COLUMN id SET DEFAULT nextval('public.ingredient_sections_id_seq'::regclass);


--
-- Name: ingredients id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingredients ALTER COLUMN id SET DEFAULT nextval('public.ingredients_id_seq'::regclass);


--
-- Name: languages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.languages ALTER COLUMN id SET DEFAULT nextval('public.languages_id_seq'::regclass);


--
-- Name: likes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.likes ALTER COLUMN id SET DEFAULT nextval('public.likes_id_seq'::regclass);


--
-- Name: people id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.people ALTER COLUMN id SET DEFAULT nextval('public.people_id_seq'::regclass);


--
-- Name: person_mutes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.person_mutes ALTER COLUMN id SET DEFAULT nextval('public.person_mutes_id_seq'::regclass);


--
-- Name: person_social_media_accounts id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.person_social_media_accounts ALTER COLUMN id SET DEFAULT nextval('public.person_social_media_accounts_id_seq'::regclass);


--
-- Name: recipe_cuisines id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipe_cuisines ALTER COLUMN id SET DEFAULT nextval('public.recipe_cuisines_id_seq'::regclass);


--
-- Name: recipe_food_types id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipe_food_types ALTER COLUMN id SET DEFAULT nextval('public.recipe_food_types_id_seq'::regclass);


--
-- Name: recipes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipes ALTER COLUMN id SET DEFAULT nextval('public.recipes_id_seq'::regclass);


--
-- Name: sessions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions ALTER COLUMN id SET DEFAULT nextval('public.sessions_id_seq'::regclass);


--
-- Name: snags id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.snags ALTER COLUMN id SET DEFAULT nextval('public.snags_id_seq'::regclass);


--
-- Name: social_media_platforms id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.social_media_platforms ALTER COLUMN id SET DEFAULT nextval('public.social_media_platforms_id_seq'::regclass);


--
-- Name: solid_cable_messages id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_cable_messages ALTER COLUMN id SET DEFAULT nextval('public.solid_cable_messages_id_seq'::regclass);


--
-- Name: solid_cache_entries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_cache_entries ALTER COLUMN id SET DEFAULT nextval('public.solid_cache_entries_id_seq'::regclass);


--
-- Name: solid_queue_batch_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batch_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_batch_executions_id_seq'::regclass);


--
-- Name: solid_queue_batches id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batches ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_batches_id_seq'::regclass);


--
-- Name: solid_queue_blocked_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_blocked_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_blocked_executions_id_seq'::regclass);


--
-- Name: solid_queue_claimed_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_claimed_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_claimed_executions_id_seq'::regclass);


--
-- Name: solid_queue_failed_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_failed_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_failed_executions_id_seq'::regclass);


--
-- Name: solid_queue_jobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_jobs ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_jobs_id_seq'::regclass);


--
-- Name: solid_queue_pauses id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_pauses ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_pauses_id_seq'::regclass);


--
-- Name: solid_queue_processes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_processes ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_processes_id_seq'::regclass);


--
-- Name: solid_queue_ready_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_ready_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_ready_executions_id_seq'::regclass);


--
-- Name: solid_queue_recurring_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_recurring_executions_id_seq'::regclass);


--
-- Name: solid_queue_recurring_tasks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_tasks ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_recurring_tasks_id_seq'::regclass);


--
-- Name: solid_queue_scheduled_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_scheduled_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_scheduled_executions_id_seq'::regclass);


--
-- Name: solid_queue_semaphores id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_semaphores ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_semaphores_id_seq'::regclass);


--
-- Name: user_app_settings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_app_settings ALTER COLUMN id SET DEFAULT nextval('public.user_app_settings_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: action_text_rich_texts action_text_rich_texts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.action_text_rich_texts
    ADD CONSTRAINT action_text_rich_texts_pkey PRIMARY KEY (id);


--
-- Name: active_storage_attachments active_storage_attachments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT active_storage_attachments_pkey PRIMARY KEY (id);


--
-- Name: active_storage_blobs active_storage_blobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs
    ADD CONSTRAINT active_storage_blobs_pkey PRIMARY KEY (id);


--
-- Name: active_storage_variant_records active_storage_variant_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT active_storage_variant_records_pkey PRIMARY KEY (id);


--
-- Name: app_permissions app_permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_permissions
    ADD CONSTRAINT app_permissions_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: blog_categories blog_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_categories
    ADD CONSTRAINT blog_categories_pkey PRIMARY KEY (id);


--
-- Name: blog_post_authors blog_post_authors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_post_authors
    ADD CONSTRAINT blog_post_authors_pkey PRIMARY KEY (id);


--
-- Name: blog_posts blog_posts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_posts
    ADD CONSTRAINT blog_posts_pkey PRIMARY KEY (id);


--
-- Name: comments comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments
    ADD CONSTRAINT comments_pkey PRIMARY KEY (id);


--
-- Name: contacts contacts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts
    ADD CONSTRAINT contacts_pkey PRIMARY KEY (id);


--
-- Name: cuisines cuisines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cuisines
    ADD CONSTRAINT cuisines_pkey PRIMARY KEY (id);


--
-- Name: dossier_achievement_skills dossier_achievement_skills_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_achievement_skills
    ADD CONSTRAINT dossier_achievement_skills_pkey PRIMARY KEY (id);


--
-- Name: dossier_achievements dossier_achievements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_achievements
    ADD CONSTRAINT dossier_achievements_pkey PRIMARY KEY (id);


--
-- Name: dossier_assignment_partners dossier_assignment_partners_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignment_partners
    ADD CONSTRAINT dossier_assignment_partners_pkey PRIMARY KEY (id);


--
-- Name: dossier_assignment_skills dossier_assignment_skills_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignment_skills
    ADD CONSTRAINT dossier_assignment_skills_pkey PRIMARY KEY (id);


--
-- Name: dossier_assignments dossier_assignments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignments
    ADD CONSTRAINT dossier_assignments_pkey PRIMARY KEY (id);


--
-- Name: dossier_colleagues dossier_colleagues_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_colleagues
    ADD CONSTRAINT dossier_colleagues_pkey PRIMARY KEY (id);


--
-- Name: dossier_contribution_skills dossier_contribution_skills_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_contribution_skills
    ADD CONSTRAINT dossier_contribution_skills_pkey PRIMARY KEY (id);


--
-- Name: dossier_contributions dossier_contributions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_contributions
    ADD CONSTRAINT dossier_contributions_pkey PRIMARY KEY (id);


--
-- Name: dossier_credential_skills dossier_credential_skills_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credential_skills
    ADD CONSTRAINT dossier_credential_skills_pkey PRIMARY KEY (id);


--
-- Name: dossier_credential_types dossier_credential_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credential_types
    ADD CONSTRAINT dossier_credential_types_pkey PRIMARY KEY (id);


--
-- Name: dossier_credentials dossier_credentials_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credentials
    ADD CONSTRAINT dossier_credentials_pkey PRIMARY KEY (id);


--
-- Name: dossier_cv_variant_items dossier_cv_variant_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_cv_variant_items
    ADD CONSTRAINT dossier_cv_variant_items_pkey PRIMARY KEY (id);


--
-- Name: dossier_cv_variants dossier_cv_variants_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_cv_variants
    ADD CONSTRAINT dossier_cv_variants_pkey PRIMARY KEY (id);


--
-- Name: dossier_employment_types dossier_employment_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_employment_types
    ADD CONSTRAINT dossier_employment_types_pkey PRIMARY KEY (id);


--
-- Name: dossier_engagement_colleagues dossier_engagement_colleagues_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_engagement_colleagues
    ADD CONSTRAINT dossier_engagement_colleagues_pkey PRIMARY KEY (id);


--
-- Name: dossier_engagements dossier_engagements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_engagements
    ADD CONSTRAINT dossier_engagements_pkey PRIMARY KEY (id);


--
-- Name: dossier_industries dossier_industries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_industries
    ADD CONSTRAINT dossier_industries_pkey PRIMARY KEY (id);


--
-- Name: dossier_locations dossier_locations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_locations
    ADD CONSTRAINT dossier_locations_pkey PRIMARY KEY (id);


--
-- Name: dossier_organisations dossier_organisations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_organisations
    ADD CONSTRAINT dossier_organisations_pkey PRIMARY KEY (id);


--
-- Name: dossier_profiles dossier_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_profiles
    ADD CONSTRAINT dossier_profiles_pkey PRIMARY KEY (id);


--
-- Name: dossier_roles dossier_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_roles
    ADD CONSTRAINT dossier_roles_pkey PRIMARY KEY (id);


--
-- Name: dossier_skill_categories dossier_skill_categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_skill_categories
    ADD CONSTRAINT dossier_skill_categories_pkey PRIMARY KEY (id);


--
-- Name: dossier_skills dossier_skills_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_skills
    ADD CONSTRAINT dossier_skills_pkey PRIMARY KEY (id);


--
-- Name: dossier_staff_members dossier_staff_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_staff_members
    ADD CONSTRAINT dossier_staff_members_pkey PRIMARY KEY (id);


--
-- Name: event_mutes event_mutes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_mutes
    ADD CONSTRAINT event_mutes_pkey PRIMARY KEY (id);


--
-- Name: event_people event_people_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_people
    ADD CONSTRAINT event_people_pkey PRIMARY KEY (id);


--
-- Name: event_type_mutes event_type_mutes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_type_mutes
    ADD CONSTRAINT event_type_mutes_pkey PRIMARY KEY (id);


--
-- Name: event_types event_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_types
    ADD CONSTRAINT event_types_pkey PRIMARY KEY (id);


--
-- Name: events events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT events_pkey PRIMARY KEY (id);


--
-- Name: food_types food_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.food_types
    ADD CONSTRAINT food_types_pkey PRIMARY KEY (id);


--
-- Name: friendly_id_slugs friendly_id_slugs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.friendly_id_slugs
    ADD CONSTRAINT friendly_id_slugs_pkey PRIMARY KEY (id);


--
-- Name: guide_pages guide_pages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.guide_pages
    ADD CONSTRAINT guide_pages_pkey PRIMARY KEY (id);


--
-- Name: ingredient_sections ingredient_sections_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingredient_sections
    ADD CONSTRAINT ingredient_sections_pkey PRIMARY KEY (id);


--
-- Name: ingredients ingredients_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingredients
    ADD CONSTRAINT ingredients_pkey PRIMARY KEY (id);


--
-- Name: languages languages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.languages
    ADD CONSTRAINT languages_pkey PRIMARY KEY (id);


--
-- Name: likes likes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.likes
    ADD CONSTRAINT likes_pkey PRIMARY KEY (id);


--
-- Name: people people_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.people
    ADD CONSTRAINT people_pkey PRIMARY KEY (id);


--
-- Name: person_mutes person_mutes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.person_mutes
    ADD CONSTRAINT person_mutes_pkey PRIMARY KEY (id);


--
-- Name: person_social_media_accounts person_social_media_accounts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.person_social_media_accounts
    ADD CONSTRAINT person_social_media_accounts_pkey PRIMARY KEY (id);


--
-- Name: recipe_cuisines recipe_cuisines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipe_cuisines
    ADD CONSTRAINT recipe_cuisines_pkey PRIMARY KEY (id);


--
-- Name: recipe_food_types recipe_food_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipe_food_types
    ADD CONSTRAINT recipe_food_types_pkey PRIMARY KEY (id);


--
-- Name: recipes recipes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipes
    ADD CONSTRAINT recipes_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- Name: snags snags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.snags
    ADD CONSTRAINT snags_pkey PRIMARY KEY (id);


--
-- Name: social_media_platforms social_media_platforms_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.social_media_platforms
    ADD CONSTRAINT social_media_platforms_pkey PRIMARY KEY (id);


--
-- Name: solid_cable_messages solid_cable_messages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_cable_messages
    ADD CONSTRAINT solid_cable_messages_pkey PRIMARY KEY (id);


--
-- Name: solid_cache_entries solid_cache_entries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_cache_entries
    ADD CONSTRAINT solid_cache_entries_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_batch_executions solid_queue_batch_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batch_executions
    ADD CONSTRAINT solid_queue_batch_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_batches solid_queue_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batches
    ADD CONSTRAINT solid_queue_batches_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_blocked_executions solid_queue_blocked_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_blocked_executions
    ADD CONSTRAINT solid_queue_blocked_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_claimed_executions solid_queue_claimed_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_claimed_executions
    ADD CONSTRAINT solid_queue_claimed_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_failed_executions solid_queue_failed_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_failed_executions
    ADD CONSTRAINT solid_queue_failed_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_jobs solid_queue_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_jobs
    ADD CONSTRAINT solid_queue_jobs_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_pauses solid_queue_pauses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_pauses
    ADD CONSTRAINT solid_queue_pauses_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_processes solid_queue_processes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_processes
    ADD CONSTRAINT solid_queue_processes_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_ready_executions solid_queue_ready_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_ready_executions
    ADD CONSTRAINT solid_queue_ready_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_recurring_executions solid_queue_recurring_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_executions
    ADD CONSTRAINT solid_queue_recurring_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_recurring_tasks solid_queue_recurring_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_tasks
    ADD CONSTRAINT solid_queue_recurring_tasks_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_scheduled_executions solid_queue_scheduled_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_scheduled_executions
    ADD CONSTRAINT solid_queue_scheduled_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_semaphores solid_queue_semaphores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_semaphores
    ADD CONSTRAINT solid_queue_semaphores_pkey PRIMARY KEY (id);


--
-- Name: user_app_settings user_app_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_app_settings
    ADD CONSTRAINT user_app_settings_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: idx_on_achievement_id_skill_id_e49d09dc5c; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_achievement_id_skill_id_e49d09dc5c ON public.dossier_achievement_skills USING btree (achievement_id, skill_id);


--
-- Name: idx_on_contribution_id_skill_id_4da350203b; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_contribution_id_skill_id_4da350203b ON public.dossier_contribution_skills USING btree (contribution_id, skill_id);


--
-- Name: idx_on_engagement_id_person_id_a68f3329b0; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_engagement_id_person_id_a68f3329b0 ON public.dossier_engagement_colleagues USING btree (engagement_id, person_id);


--
-- Name: index_action_text_rich_texts_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_action_text_rich_texts_uniqueness ON public.action_text_rich_texts USING btree (record_type, record_id, name);


--
-- Name: index_active_storage_attachments_on_blob_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_storage_attachments_on_blob_id ON public.active_storage_attachments USING btree (blob_id);


--
-- Name: index_active_storage_attachments_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_attachments_uniqueness ON public.active_storage_attachments USING btree (record_type, record_id, name, blob_id);


--
-- Name: index_active_storage_blobs_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_blobs_on_key ON public.active_storage_blobs USING btree (key);


--
-- Name: index_active_storage_variant_records_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_variant_records_uniqueness ON public.active_storage_variant_records USING btree (blob_id, variation_digest);


--
-- Name: index_app_permissions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_app_permissions_on_user_id ON public.app_permissions USING btree (user_id);


--
-- Name: index_app_permissions_on_user_id_and_app_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_app_permissions_on_user_id_and_app_name ON public.app_permissions USING btree (user_id, app_name);


--
-- Name: index_blog_categories_on_icon; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_blog_categories_on_icon ON public.blog_categories USING btree (icon);


--
-- Name: index_blog_categories_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_blog_categories_on_lower_name ON public.blog_categories USING btree (lower((name)::text));


--
-- Name: index_blog_categories_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_blog_categories_on_slug ON public.blog_categories USING btree (slug);


--
-- Name: index_blog_post_authors_on_blog_post_id_and_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_blog_post_authors_on_blog_post_id_and_user_id ON public.blog_post_authors USING btree (blog_post_id, user_id);


--
-- Name: index_blog_posts_on_blog_category_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blog_posts_on_blog_category_id ON public.blog_posts USING btree (blog_category_id);


--
-- Name: index_blog_posts_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_blog_posts_on_deleted_at ON public.blog_posts USING btree (deleted_at);


--
-- Name: index_blog_posts_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_blog_posts_on_slug ON public.blog_posts USING btree (slug);


--
-- Name: index_blog_posts_on_user_id_and_title; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_blog_posts_on_user_id_and_title ON public.blog_posts USING btree (user_id, title);


--
-- Name: index_comments_on_commentable_type_and_commentable_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_comments_on_commentable_type_and_commentable_id ON public.comments USING btree (commentable_type, commentable_id);


--
-- Name: index_comments_on_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_comments_on_parent_id ON public.comments USING btree (parent_id);


--
-- Name: index_comments_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_comments_on_user_id ON public.comments USING btree (user_id);


--
-- Name: index_contacts_on_user_id_and_contact_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_contacts_on_user_id_and_contact_id ON public.contacts USING btree (user_id, contact_id);


--
-- Name: index_cuisines_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cuisines_on_lower_name ON public.cuisines USING btree (lower((name)::text));


--
-- Name: index_cuisines_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_cuisines_on_slug ON public.cuisines USING btree (slug);


--
-- Name: index_dossier_achievement_skills_on_achievement_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_achievement_skills_on_achievement_id ON public.dossier_achievement_skills USING btree (achievement_id);


--
-- Name: index_dossier_achievement_skills_on_skill_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_achievement_skills_on_skill_id ON public.dossier_achievement_skills USING btree (skill_id);


--
-- Name: index_dossier_achievements_on_assignment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_achievements_on_assignment_id ON public.dossier_achievements USING btree (assignment_id);


--
-- Name: index_dossier_achievements_on_assignment_id_and_position; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_achievements_on_assignment_id_and_position ON public.dossier_achievements USING btree (assignment_id, "position");


--
-- Name: index_dossier_achievements_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_achievements_on_user_id ON public.dossier_achievements USING btree (user_id);


--
-- Name: index_dossier_assignment_partners_on_organisation_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignment_partners_on_organisation_id ON public.dossier_assignment_partners USING btree (organisation_id);


--
-- Name: index_dossier_assignment_partners_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_assignment_partners_uniqueness ON public.dossier_assignment_partners USING btree (assignment_id, kind, organisation_id);


--
-- Name: index_dossier_assignment_skills_on_assignment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignment_skills_on_assignment_id ON public.dossier_assignment_skills USING btree (assignment_id);


--
-- Name: index_dossier_assignment_skills_on_skill_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignment_skills_on_skill_id ON public.dossier_assignment_skills USING btree (skill_id);


--
-- Name: index_dossier_assignment_skills_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_assignment_skills_uniqueness ON public.dossier_assignment_skills USING btree (assignment_id, skill_id, stack_slot);


--
-- Name: index_dossier_assignments_on_client_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignments_on_client_id ON public.dossier_assignments USING btree (client_id);


--
-- Name: index_dossier_assignments_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignments_on_deleted_at ON public.dossier_assignments USING btree (deleted_at);


--
-- Name: index_dossier_assignments_on_engagement_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignments_on_engagement_id ON public.dossier_assignments USING btree (engagement_id);


--
-- Name: index_dossier_assignments_on_engagement_id_and_position; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignments_on_engagement_id_and_position ON public.dossier_assignments USING btree (engagement_id, "position");


--
-- Name: index_dossier_assignments_on_location_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignments_on_location_id ON public.dossier_assignments USING btree (location_id);


--
-- Name: index_dossier_assignments_on_role_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignments_on_role_id ON public.dossier_assignments USING btree (role_id);


--
-- Name: index_dossier_assignments_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_assignments_on_user_id ON public.dossier_assignments USING btree (user_id);


--
-- Name: index_dossier_colleagues_on_assignment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_colleagues_on_assignment_id ON public.dossier_colleagues USING btree (assignment_id);


--
-- Name: index_dossier_colleagues_on_person_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_colleagues_on_person_id ON public.dossier_colleagues USING btree (person_id);


--
-- Name: index_dossier_contribution_skills_on_contribution_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_contribution_skills_on_contribution_id ON public.dossier_contribution_skills USING btree (contribution_id);


--
-- Name: index_dossier_contribution_skills_on_skill_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_contribution_skills_on_skill_id ON public.dossier_contribution_skills USING btree (skill_id);


--
-- Name: index_dossier_contributions_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_contributions_on_deleted_at ON public.dossier_contributions USING btree (deleted_at);


--
-- Name: index_dossier_contributions_on_engagement_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_contributions_on_engagement_id ON public.dossier_contributions USING btree (engagement_id);


--
-- Name: index_dossier_contributions_on_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_contributions_on_event_id ON public.dossier_contributions USING btree (event_id);


--
-- Name: index_dossier_contributions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_contributions_on_user_id ON public.dossier_contributions USING btree (user_id);


--
-- Name: index_dossier_credential_skills_on_credential_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_credential_skills_on_credential_id ON public.dossier_credential_skills USING btree (credential_id);


--
-- Name: index_dossier_credential_skills_on_credential_id_and_skill_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_credential_skills_on_credential_id_and_skill_id ON public.dossier_credential_skills USING btree (credential_id, skill_id);


--
-- Name: index_dossier_credential_skills_on_skill_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_credential_skills_on_skill_id ON public.dossier_credential_skills USING btree (skill_id);


--
-- Name: index_dossier_credential_types_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_credential_types_on_lower_name ON public.dossier_credential_types USING btree (lower((name)::text));


--
-- Name: index_dossier_credential_types_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_credential_types_on_slug ON public.dossier_credential_types USING btree (slug);


--
-- Name: index_dossier_credentials_on_assignment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_credentials_on_assignment_id ON public.dossier_credentials USING btree (assignment_id);


--
-- Name: index_dossier_credentials_on_credential_type_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_credentials_on_credential_type_id ON public.dossier_credentials USING btree (credential_type_id);


--
-- Name: index_dossier_credentials_on_engagement_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_credentials_on_engagement_id ON public.dossier_credentials USING btree (engagement_id);


--
-- Name: index_dossier_credentials_on_provider_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_credentials_on_provider_id ON public.dossier_credentials USING btree (provider_id);


--
-- Name: index_dossier_credentials_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_credentials_on_user_id ON public.dossier_credentials USING btree (user_id);


--
-- Name: index_dossier_credentials_on_user_id_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_credentials_on_user_id_and_status ON public.dossier_credentials USING btree (user_id, status);


--
-- Name: index_dossier_cv_variant_items_on_item; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_cv_variant_items_on_item ON public.dossier_cv_variant_items USING btree (item_type, item_id);


--
-- Name: index_dossier_cv_variant_items_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_cv_variant_items_uniqueness ON public.dossier_cv_variant_items USING btree (cv_variant_id, item_type, item_id);


--
-- Name: index_dossier_cv_variants_on_based_on_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_cv_variants_on_based_on_id ON public.dossier_cv_variants USING btree (based_on_id);


--
-- Name: index_dossier_cv_variants_on_user_and_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_cv_variants_on_user_and_lower_name ON public.dossier_cv_variants USING btree (user_id, lower((name)::text));


--
-- Name: index_dossier_cv_variants_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_cv_variants_on_user_id ON public.dossier_cv_variants USING btree (user_id);


--
-- Name: index_dossier_employment_types_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_employment_types_on_lower_name ON public.dossier_employment_types USING btree (lower((name)::text));


--
-- Name: index_dossier_employment_types_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_employment_types_on_slug ON public.dossier_employment_types USING btree (slug);


--
-- Name: index_dossier_engagement_colleagues_on_engagement_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_engagement_colleagues_on_engagement_id ON public.dossier_engagement_colleagues USING btree (engagement_id);


--
-- Name: index_dossier_engagement_colleagues_on_person_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_engagement_colleagues_on_person_id ON public.dossier_engagement_colleagues USING btree (person_id);


--
-- Name: index_dossier_engagements_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_engagements_on_deleted_at ON public.dossier_engagements USING btree (deleted_at);


--
-- Name: index_dossier_engagements_on_employer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_engagements_on_employer_id ON public.dossier_engagements USING btree (employer_id);


--
-- Name: index_dossier_engagements_on_employment_type_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_engagements_on_employment_type_id ON public.dossier_engagements USING btree (employment_type_id);


--
-- Name: index_dossier_engagements_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_engagements_on_user_id ON public.dossier_engagements USING btree (user_id);


--
-- Name: index_dossier_industries_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_industries_on_lower_name ON public.dossier_industries USING btree (lower((name)::text));


--
-- Name: index_dossier_industries_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_industries_on_slug ON public.dossier_industries USING btree (slug);


--
-- Name: index_dossier_locations_on_lower_country_and_city; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_locations_on_lower_country_and_city ON public.dossier_locations USING btree (lower((country)::text), lower((city)::text));


--
-- Name: index_dossier_locations_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_locations_on_slug ON public.dossier_locations USING btree (slug);


--
-- Name: index_dossier_organisations_on_industry_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_organisations_on_industry_id ON public.dossier_organisations USING btree (industry_id);


--
-- Name: index_dossier_organisations_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_organisations_on_lower_name ON public.dossier_organisations USING btree (lower((name)::text));


--
-- Name: index_dossier_organisations_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_organisations_on_slug ON public.dossier_organisations USING btree (slug);


--
-- Name: index_dossier_profiles_on_location_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_profiles_on_location_id ON public.dossier_profiles USING btree (location_id);


--
-- Name: index_dossier_profiles_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_profiles_on_user_id ON public.dossier_profiles USING btree (user_id);


--
-- Name: index_dossier_roles_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_roles_on_lower_name ON public.dossier_roles USING btree (lower((name)::text));


--
-- Name: index_dossier_roles_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_roles_on_slug ON public.dossier_roles USING btree (slug);


--
-- Name: index_dossier_skill_categories_on_parent_and_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_skill_categories_on_parent_and_lower_name ON public.dossier_skill_categories USING btree (COALESCE(parent_id, (0)::bigint), lower((name)::text));


--
-- Name: index_dossier_skill_categories_on_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_skill_categories_on_parent_id ON public.dossier_skill_categories USING btree (parent_id);


--
-- Name: index_dossier_skill_categories_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_skill_categories_on_slug ON public.dossier_skill_categories USING btree (slug);


--
-- Name: index_dossier_skills_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_skills_on_lower_name ON public.dossier_skills USING btree (lower((name)::text));


--
-- Name: index_dossier_skills_on_parent_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_skills_on_parent_id ON public.dossier_skills USING btree (parent_id);


--
-- Name: index_dossier_skills_on_skill_category_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_skills_on_skill_category_id ON public.dossier_skills USING btree (skill_category_id);


--
-- Name: index_dossier_skills_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_dossier_skills_on_slug ON public.dossier_skills USING btree (slug);


--
-- Name: index_dossier_skills_on_vendor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_skills_on_vendor_id ON public.dossier_skills USING btree (vendor_id);


--
-- Name: index_dossier_staff_members_on_assignment_partner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_staff_members_on_assignment_partner_id ON public.dossier_staff_members USING btree (assignment_partner_id);


--
-- Name: index_dossier_staff_members_on_person_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_dossier_staff_members_on_person_id ON public.dossier_staff_members USING btree (person_id);


--
-- Name: index_event_mutes_on_user_id_and_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_event_mutes_on_user_id_and_event_id ON public.event_mutes USING btree (user_id, event_id);


--
-- Name: index_event_people_on_event_id_and_person_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_event_people_on_event_id_and_person_id ON public.event_people USING btree (event_id, person_id);


--
-- Name: index_event_type_mutes_on_user_id_and_event_type_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_event_type_mutes_on_user_id_and_event_type_id ON public.event_type_mutes USING btree (user_id, event_type_id);


--
-- Name: index_event_types_on_icon; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_event_types_on_icon ON public.event_types USING btree (icon);


--
-- Name: index_event_types_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_event_types_on_lower_name ON public.event_types USING btree (lower((name)::text));


--
-- Name: index_event_types_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_event_types_on_slug ON public.event_types USING btree (slug);


--
-- Name: index_events_on_event_type_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_events_on_event_type_id ON public.events USING btree (event_type_id);


--
-- Name: index_events_on_month_day; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_events_on_month_day ON public.events USING btree (month, day);


--
-- Name: index_events_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_events_on_slug ON public.events USING btree (slug);


--
-- Name: index_events_on_title; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_events_on_title ON public.events USING btree (title);


--
-- Name: index_events_on_updater_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_events_on_updater_id ON public.events USING btree (updater_id);


--
-- Name: index_events_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_events_on_user_id ON public.events USING btree (user_id);


--
-- Name: index_events_on_year_month_day; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_events_on_year_month_day ON public.events USING btree (year, month, day);


--
-- Name: index_food_types_on_icon; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_food_types_on_icon ON public.food_types USING btree (icon);


--
-- Name: index_food_types_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_food_types_on_lower_name ON public.food_types USING btree (lower((name)::text));


--
-- Name: index_food_types_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_food_types_on_slug ON public.food_types USING btree (slug);


--
-- Name: index_friendly_id_slugs_on_slug_and_sluggable_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_friendly_id_slugs_on_slug_and_sluggable_type ON public.friendly_id_slugs USING btree (slug, sluggable_type);


--
-- Name: index_friendly_id_slugs_on_slug_and_sluggable_type_and_scope; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_friendly_id_slugs_on_slug_and_sluggable_type_and_scope ON public.friendly_id_slugs USING btree (slug, sluggable_type, scope);


--
-- Name: index_friendly_id_slugs_on_sluggable_type_and_sluggable_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_friendly_id_slugs_on_sluggable_type_and_sluggable_id ON public.friendly_id_slugs USING btree (sluggable_type, sluggable_id);


--
-- Name: index_guide_pages_on_app_section; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_guide_pages_on_app_section ON public.guide_pages USING btree (app_section);


--
-- Name: index_guide_pages_on_lower_title; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_guide_pages_on_lower_title ON public.guide_pages USING btree (lower((title)::text));


--
-- Name: index_guide_pages_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_guide_pages_on_slug ON public.guide_pages USING btree (slug);


--
-- Name: index_ingredient_sections_on_recipe_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingredient_sections_on_recipe_id ON public.ingredient_sections USING btree (recipe_id);


--
-- Name: index_ingredients_on_ingredient_section_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ingredients_on_ingredient_section_id ON public.ingredients USING btree (ingredient_section_id);


--
-- Name: index_languages_on_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_languages_on_code ON public.languages USING btree (code);


--
-- Name: index_languages_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_languages_on_lower_name ON public.languages USING btree (lower((name)::text));


--
-- Name: index_languages_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_languages_on_slug ON public.languages USING btree (slug);


--
-- Name: index_likes_on_likeable_type_and_likeable_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_likes_on_likeable_type_and_likeable_id ON public.likes USING btree (likeable_type, likeable_id);


--
-- Name: index_likes_on_user_and_likeable; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_likes_on_user_and_likeable ON public.likes USING btree (user_id, likeable_type, likeable_id);


--
-- Name: index_likes_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_likes_on_user_id ON public.likes USING btree (user_id);


--
-- Name: index_people_on_full_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_people_on_full_name ON public.people USING btree (first_name, middle_name, last_name);


--
-- Name: index_people_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_people_on_slug ON public.people USING btree (slug);


--
-- Name: index_people_on_updater_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_people_on_updater_id ON public.people USING btree (updater_id);


--
-- Name: index_people_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_people_on_user_id ON public.people USING btree (user_id);


--
-- Name: index_person_mutes_on_user_id_and_person_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_person_mutes_on_user_id_and_person_id ON public.person_mutes USING btree (user_id, person_id);


--
-- Name: index_person_social_media_accounts_on_person_and_platform; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_person_social_media_accounts_on_person_and_platform ON public.person_social_media_accounts USING btree (person_id, social_media_platform_id);


--
-- Name: index_person_social_media_accounts_on_person_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_person_social_media_accounts_on_person_id ON public.person_social_media_accounts USING btree (person_id);


--
-- Name: index_person_social_media_accounts_on_social_media_platform_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_person_social_media_accounts_on_social_media_platform_id ON public.person_social_media_accounts USING btree (social_media_platform_id);


--
-- Name: index_recipe_cuisines_on_cuisine_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_recipe_cuisines_on_cuisine_id ON public.recipe_cuisines USING btree (cuisine_id);


--
-- Name: index_recipe_cuisines_on_recipe_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_recipe_cuisines_on_recipe_id ON public.recipe_cuisines USING btree (recipe_id);


--
-- Name: index_recipe_cuisines_on_recipe_id_and_cuisine_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_recipe_cuisines_on_recipe_id_and_cuisine_id ON public.recipe_cuisines USING btree (recipe_id, cuisine_id);


--
-- Name: index_recipe_food_types_on_food_type_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_recipe_food_types_on_food_type_id ON public.recipe_food_types USING btree (food_type_id);


--
-- Name: index_recipe_food_types_on_recipe_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_recipe_food_types_on_recipe_id ON public.recipe_food_types USING btree (recipe_id);


--
-- Name: index_recipe_food_types_on_recipe_id_and_food_type_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_recipe_food_types_on_recipe_id_and_food_type_id ON public.recipe_food_types USING btree (recipe_id, food_type_id);


--
-- Name: index_recipes_on_deleted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_recipes_on_deleted_at ON public.recipes USING btree (deleted_at);


--
-- Name: index_recipes_on_language_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_recipes_on_language_id ON public.recipes USING btree (language_id);


--
-- Name: index_recipes_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_recipes_on_slug ON public.recipes USING btree (slug);


--
-- Name: index_recipes_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_recipes_on_user_id ON public.recipes USING btree (user_id);


--
-- Name: index_recipes_on_user_id_and_title; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_recipes_on_user_id_and_title ON public.recipes USING btree (user_id, title);


--
-- Name: index_sessions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_sessions_on_user_id ON public.sessions USING btree (user_id);


--
-- Name: index_snags_on_app; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_snags_on_app ON public.snags USING btree (app);


--
-- Name: index_snags_on_priority; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_snags_on_priority ON public.snags USING btree (priority);


--
-- Name: index_snags_on_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_snags_on_status ON public.snags USING btree (status);


--
-- Name: index_snags_on_todo_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_snags_on_todo_key ON public.snags USING btree (todo_key) WHERE (todo_key IS NOT NULL);


--
-- Name: index_snags_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_snags_on_user_id ON public.snags USING btree (user_id);


--
-- Name: index_social_media_platforms_on_lower_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_social_media_platforms_on_lower_name ON public.social_media_platforms USING btree (lower((name)::text));


--
-- Name: index_social_media_platforms_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_social_media_platforms_on_slug ON public.social_media_platforms USING btree (slug);


--
-- Name: index_solid_cable_messages_on_channel_hash; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_cable_messages_on_channel_hash ON public.solid_cable_messages USING btree (channel_hash);


--
-- Name: index_solid_cable_messages_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_cable_messages_on_created_at ON public.solid_cable_messages USING btree (created_at);


--
-- Name: index_solid_cache_entries_on_byte_size; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_cache_entries_on_byte_size ON public.solid_cache_entries USING btree (byte_size);


--
-- Name: index_solid_cache_entries_on_key_hash; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_cache_entries_on_key_hash ON public.solid_cache_entries USING btree (key_hash);


--
-- Name: index_solid_cache_entries_on_key_hash_and_byte_size; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_cache_entries_on_key_hash_and_byte_size ON public.solid_cache_entries USING btree (key_hash, byte_size);


--
-- Name: index_solid_queue_batch_executions_on_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_batch_executions_on_batch_id ON public.solid_queue_batch_executions USING btree (batch_id);


--
-- Name: index_solid_queue_batch_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_batch_executions_on_job_id ON public.solid_queue_batch_executions USING btree (job_id);


--
-- Name: index_solid_queue_batches_on_active_job_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_batches_on_active_job_batch_id ON public.solid_queue_batches USING btree (active_job_batch_id);


--
-- Name: index_solid_queue_batches_on_finished_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_batches_on_finished_at ON public.solid_queue_batches USING btree (finished_at);


--
-- Name: index_solid_queue_blocked_executions_for_maintenance; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_blocked_executions_for_maintenance ON public.solid_queue_blocked_executions USING btree (expires_at, concurrency_key);


--
-- Name: index_solid_queue_blocked_executions_for_release; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_blocked_executions_for_release ON public.solid_queue_blocked_executions USING btree (concurrency_key, priority, job_id);


--
-- Name: index_solid_queue_blocked_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_blocked_executions_on_job_id ON public.solid_queue_blocked_executions USING btree (job_id);


--
-- Name: index_solid_queue_claimed_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_claimed_executions_on_job_id ON public.solid_queue_claimed_executions USING btree (job_id);


--
-- Name: index_solid_queue_claimed_executions_on_process_id_and_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_claimed_executions_on_process_id_and_job_id ON public.solid_queue_claimed_executions USING btree (process_id, job_id);


--
-- Name: index_solid_queue_dispatch_all; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_dispatch_all ON public.solid_queue_scheduled_executions USING btree (scheduled_at, priority, job_id);


--
-- Name: index_solid_queue_failed_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_failed_executions_on_job_id ON public.solid_queue_failed_executions USING btree (job_id);


--
-- Name: index_solid_queue_jobs_for_alerting; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_for_alerting ON public.solid_queue_jobs USING btree (scheduled_at, finished_at);


--
-- Name: index_solid_queue_jobs_for_filtering; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_for_filtering ON public.solid_queue_jobs USING btree (queue_name, finished_at);


--
-- Name: index_solid_queue_jobs_on_active_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_on_active_job_id ON public.solid_queue_jobs USING btree (active_job_id);


--
-- Name: index_solid_queue_jobs_on_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_on_batch_id ON public.solid_queue_jobs USING btree (batch_id);


--
-- Name: index_solid_queue_jobs_on_class_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_on_class_name ON public.solid_queue_jobs USING btree (class_name);


--
-- Name: index_solid_queue_jobs_on_finished_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_on_finished_at ON public.solid_queue_jobs USING btree (finished_at);


--
-- Name: index_solid_queue_pauses_on_queue_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_pauses_on_queue_name ON public.solid_queue_pauses USING btree (queue_name);


--
-- Name: index_solid_queue_poll_all; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_poll_all ON public.solid_queue_ready_executions USING btree (priority, job_id);


--
-- Name: index_solid_queue_poll_by_queue; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_poll_by_queue ON public.solid_queue_ready_executions USING btree (queue_name, priority, job_id);


--
-- Name: index_solid_queue_processes_on_last_heartbeat_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_processes_on_last_heartbeat_at ON public.solid_queue_processes USING btree (last_heartbeat_at);


--
-- Name: index_solid_queue_processes_on_name_and_supervisor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_processes_on_name_and_supervisor_id ON public.solid_queue_processes USING btree (name, supervisor_id);


--
-- Name: index_solid_queue_processes_on_supervisor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_processes_on_supervisor_id ON public.solid_queue_processes USING btree (supervisor_id);


--
-- Name: index_solid_queue_ready_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_ready_executions_on_job_id ON public.solid_queue_ready_executions USING btree (job_id);


--
-- Name: index_solid_queue_recurring_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_recurring_executions_on_job_id ON public.solid_queue_recurring_executions USING btree (job_id);


--
-- Name: index_solid_queue_recurring_executions_on_task_key_and_run_at; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_recurring_executions_on_task_key_and_run_at ON public.solid_queue_recurring_executions USING btree (task_key, run_at);


--
-- Name: index_solid_queue_recurring_tasks_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_recurring_tasks_on_key ON public.solid_queue_recurring_tasks USING btree (key);


--
-- Name: index_solid_queue_recurring_tasks_on_static; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_recurring_tasks_on_static ON public.solid_queue_recurring_tasks USING btree (static);


--
-- Name: index_solid_queue_scheduled_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_scheduled_executions_on_job_id ON public.solid_queue_scheduled_executions USING btree (job_id);


--
-- Name: index_solid_queue_semaphores_on_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_semaphores_on_expires_at ON public.solid_queue_semaphores USING btree (expires_at);


--
-- Name: index_solid_queue_semaphores_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_semaphores_on_key ON public.solid_queue_semaphores USING btree (key);


--
-- Name: index_solid_queue_semaphores_on_key_and_value; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_semaphores_on_key_and_value ON public.solid_queue_semaphores USING btree (key, value);


--
-- Name: index_user_app_settings_on_default_language_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_app_settings_on_default_language_id ON public.user_app_settings USING btree (default_language_id);


--
-- Name: index_user_app_settings_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_user_app_settings_on_user_id ON public.user_app_settings USING btree (user_id);


--
-- Name: index_user_app_settings_on_user_id_and_app_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_user_app_settings_on_user_id_and_app_name ON public.user_app_settings USING btree (user_id, app_name);


--
-- Name: index_users_on_email_address; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_email_address ON public.users USING btree (email_address);


--
-- Name: index_users_on_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_status ON public.users USING btree (status);


--
-- Name: person_social_media_accounts fk_rails_0299f07efe; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.person_social_media_accounts
    ADD CONSTRAINT fk_rails_0299f07efe FOREIGN KEY (person_id) REFERENCES public.people(id);


--
-- Name: dossier_achievements fk_rails_03106214dc; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_achievements
    ADD CONSTRAINT fk_rails_03106214dc FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_contributions fk_rails_031295fc17; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_contributions
    ADD CONSTRAINT fk_rails_031295fc17 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: comments fk_rails_03de2dc08c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments
    ADD CONSTRAINT fk_rails_03de2dc08c FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_credentials fk_rails_04c24ae251; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credentials
    ADD CONSTRAINT fk_rails_04c24ae251 FOREIGN KEY (engagement_id) REFERENCES public.dossier_engagements(id);


--
-- Name: dossier_assignments fk_rails_0547a3a358; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignments
    ADD CONSTRAINT fk_rails_0547a3a358 FOREIGN KEY (location_id) REFERENCES public.dossier_locations(id);


--
-- Name: dossier_skills fk_rails_073043f878; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_skills
    ADD CONSTRAINT fk_rails_073043f878 FOREIGN KEY (skill_category_id) REFERENCES public.dossier_skill_categories(id);


--
-- Name: dossier_contribution_skills fk_rails_0b116da5aa; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_contribution_skills
    ADD CONSTRAINT fk_rails_0b116da5aa FOREIGN KEY (skill_id) REFERENCES public.dossier_skills(id);


--
-- Name: dossier_cv_variant_items fk_rails_0c2abfe759; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_cv_variant_items
    ADD CONSTRAINT fk_rails_0c2abfe759 FOREIGN KEY (cv_variant_id) REFERENCES public.dossier_cv_variants(id) ON DELETE CASCADE;


--
-- Name: dossier_colleagues fk_rails_0c8c2d0545; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_colleagues
    ADD CONSTRAINT fk_rails_0c8c2d0545 FOREIGN KEY (person_id) REFERENCES public.people(id);


--
-- Name: events fk_rails_0cb5590091; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT fk_rails_0cb5590091 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_contributions fk_rails_117af1d33d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_contributions
    ADD CONSTRAINT fk_rails_117af1d33d FOREIGN KEY (engagement_id) REFERENCES public.dossier_engagements(id);


--
-- Name: event_mutes fk_rails_11b8aecf70; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_mutes
    ADD CONSTRAINT fk_rails_11b8aecf70 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_credentials fk_rails_154c1e21df; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credentials
    ADD CONSTRAINT fk_rails_154c1e21df FOREIGN KEY (provider_id) REFERENCES public.dossier_organisations(id);


--
-- Name: dossier_engagements fk_rails_16024eb20c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_engagements
    ADD CONSTRAINT fk_rails_16024eb20c FOREIGN KEY (employment_type_id) REFERENCES public.dossier_employment_types(id);


--
-- Name: event_people fk_rails_16070d7795; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_people
    ADD CONSTRAINT fk_rails_16070d7795 FOREIGN KEY (person_id) REFERENCES public.people(id);


--
-- Name: likes fk_rails_1e09b5dabf; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.likes
    ADD CONSTRAINT fk_rails_1e09b5dabf FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_skills fk_rails_1faad92959; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_skills
    ADD CONSTRAINT fk_rails_1faad92959 FOREIGN KEY (parent_id) REFERENCES public.dossier_skills(id) ON DELETE SET NULL;


--
-- Name: snags fk_rails_242040ab65; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.snags
    ADD CONSTRAINT fk_rails_242040ab65 FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE RESTRICT;


--
-- Name: user_app_settings fk_rails_251c45444d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_app_settings
    ADD CONSTRAINT fk_rails_251c45444d FOREIGN KEY (default_language_id) REFERENCES public.languages(id) ON DELETE SET NULL;


--
-- Name: recipe_food_types fk_rails_270df21dad; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipe_food_types
    ADD CONSTRAINT fk_rails_270df21dad FOREIGN KEY (food_type_id) REFERENCES public.food_types(id);


--
-- Name: comments fk_rails_31554e7034; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments
    ADD CONSTRAINT fk_rails_31554e7034 FOREIGN KEY (parent_id) REFERENCES public.comments(id);


--
-- Name: solid_queue_recurring_executions fk_rails_318a5533ed; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_executions
    ADD CONSTRAINT fk_rails_318a5533ed FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: solid_queue_failed_executions fk_rails_39bbc7a631; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_failed_executions
    ADD CONSTRAINT fk_rails_39bbc7a631 FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: dossier_engagement_colleagues fk_rails_3b27351ecf; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_engagement_colleagues
    ADD CONSTRAINT fk_rails_3b27351ecf FOREIGN KEY (engagement_id) REFERENCES public.dossier_engagements(id);


--
-- Name: dossier_organisations fk_rails_3df8f0251e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_organisations
    ADD CONSTRAINT fk_rails_3df8f0251e FOREIGN KEY (industry_id) REFERENCES public.dossier_industries(id);


--
-- Name: dossier_credential_skills fk_rails_3e6a61609f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credential_skills
    ADD CONSTRAINT fk_rails_3e6a61609f FOREIGN KEY (credential_id) REFERENCES public.dossier_credentials(id);


--
-- Name: recipe_cuisines fk_rails_3ff95737b9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipe_cuisines
    ADD CONSTRAINT fk_rails_3ff95737b9 FOREIGN KEY (recipe_id) REFERENCES public.recipes(id);


--
-- Name: dossier_assignment_partners fk_rails_406451053d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignment_partners
    ADD CONSTRAINT fk_rails_406451053d FOREIGN KEY (assignment_id) REFERENCES public.dossier_assignments(id) ON DELETE CASCADE;


--
-- Name: solid_queue_blocked_executions fk_rails_4cd34e2228; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_blocked_executions
    ADD CONSTRAINT fk_rails_4cd34e2228 FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: event_mutes fk_rails_4e19c316c3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_mutes
    ADD CONSTRAINT fk_rails_4e19c316c3 FOREIGN KEY (event_id) REFERENCES public.events(id);


--
-- Name: dossier_achievement_skills fk_rails_58c1b5c0e9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_achievement_skills
    ADD CONSTRAINT fk_rails_58c1b5c0e9 FOREIGN KEY (achievement_id) REFERENCES public.dossier_achievements(id);


--
-- Name: dossier_credentials fk_rails_5f4f04751e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credentials
    ADD CONSTRAINT fk_rails_5f4f04751e FOREIGN KEY (credential_type_id) REFERENCES public.dossier_credential_types(id);


--
-- Name: dossier_assignments fk_rails_622791e61e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignments
    ADD CONSTRAINT fk_rails_622791e61e FOREIGN KEY (engagement_id) REFERENCES public.dossier_engagements(id);


--
-- Name: dossier_staff_members fk_rails_6824cba56e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_staff_members
    ADD CONSTRAINT fk_rails_6824cba56e FOREIGN KEY (assignment_partner_id) REFERENCES public.dossier_assignment_partners(id) ON DELETE CASCADE;


--
-- Name: dossier_staff_members fk_rails_6ade34d949; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_staff_members
    ADD CONSTRAINT fk_rails_6ade34d949 FOREIGN KEY (person_id) REFERENCES public.people(id);


--
-- Name: dossier_cv_variants fk_rails_6d3840df39; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_cv_variants
    ADD CONSTRAINT fk_rails_6d3840df39 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_assignment_skills fk_rails_6eda3c125f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignment_skills
    ADD CONSTRAINT fk_rails_6eda3c125f FOREIGN KEY (skill_id) REFERENCES public.dossier_skills(id);


--
-- Name: blog_post_authors fk_rails_70d1b5e3c1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_post_authors
    ADD CONSTRAINT fk_rails_70d1b5e3c1 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_engagement_colleagues fk_rails_72e0cb18dc; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_engagement_colleagues
    ADD CONSTRAINT fk_rails_72e0cb18dc FOREIGN KEY (person_id) REFERENCES public.people(id);


--
-- Name: sessions fk_rails_758836b4f0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_rails_758836b4f0 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: blog_post_authors fk_rails_759096bb35; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_post_authors
    ADD CONSTRAINT fk_rails_759096bb35 FOREIGN KEY (blog_post_id) REFERENCES public.blog_posts(id);


--
-- Name: events fk_rails_75f14fef31; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.events
    ADD CONSTRAINT fk_rails_75f14fef31 FOREIGN KEY (event_type_id) REFERENCES public.event_types(id);


--
-- Name: solid_queue_batch_executions fk_rails_7c5e073422; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batch_executions
    ADD CONSTRAINT fk_rails_7c5e073422 FOREIGN KEY (batch_id) REFERENCES public.solid_queue_batches(id) ON DELETE CASCADE;


--
-- Name: dossier_engagements fk_rails_802a7006a6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_engagements
    ADD CONSTRAINT fk_rails_802a7006a6 FOREIGN KEY (employer_id) REFERENCES public.dossier_organisations(id);


--
-- Name: solid_queue_ready_executions fk_rails_81fcbd66af; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_ready_executions
    ADD CONSTRAINT fk_rails_81fcbd66af FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: blog_posts fk_rails_829fc99162; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_posts
    ADD CONSTRAINT fk_rails_829fc99162 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: event_type_mutes fk_rails_832d8dfa00; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_type_mutes
    ADD CONSTRAINT fk_rails_832d8dfa00 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_assignments fk_rails_8371acc1d9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignments
    ADD CONSTRAINT fk_rails_8371acc1d9 FOREIGN KEY (role_id) REFERENCES public.dossier_roles(id);


--
-- Name: ingredient_sections fk_rails_85e5692e81; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingredient_sections
    ADD CONSTRAINT fk_rails_85e5692e81 FOREIGN KEY (recipe_id) REFERENCES public.recipes(id);


--
-- Name: user_app_settings fk_rails_8c969b3de5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_app_settings
    ADD CONSTRAINT fk_rails_8c969b3de5 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: contacts fk_rails_8d2134e55e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts
    ADD CONSTRAINT fk_rails_8d2134e55e FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: blog_posts fk_rails_915634ded9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.blog_posts
    ADD CONSTRAINT fk_rails_915634ded9 FOREIGN KEY (blog_category_id) REFERENCES public.blog_categories(id);


--
-- Name: recipes fk_rails_9606fce865; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipes
    ADD CONSTRAINT fk_rails_9606fce865 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: active_storage_variant_records fk_rails_993965df05; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT fk_rails_993965df05 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: dossier_credentials fk_rails_9c9ed2652f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credentials
    ADD CONSTRAINT fk_rails_9c9ed2652f FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: solid_queue_claimed_executions fk_rails_9cfe4d4944; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_claimed_executions
    ADD CONSTRAINT fk_rails_9cfe4d4944 FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: recipes fk_rails_a212e43289; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipes
    ADD CONSTRAINT fk_rails_a212e43289 FOREIGN KEY (language_id) REFERENCES public.languages(id);


--
-- Name: dossier_cv_variants fk_rails_a2b90c974d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_cv_variants
    ADD CONSTRAINT fk_rails_a2b90c974d FOREIGN KEY (based_on_id) REFERENCES public.dossier_cv_variants(id) ON DELETE SET NULL;


--
-- Name: event_type_mutes fk_rails_b0245c1ae8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_type_mutes
    ADD CONSTRAINT fk_rails_b0245c1ae8 FOREIGN KEY (event_type_id) REFERENCES public.event_types(id);


--
-- Name: person_mutes fk_rails_b1600aad51; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.person_mutes
    ADD CONSTRAINT fk_rails_b1600aad51 FOREIGN KEY (person_id) REFERENCES public.people(id);


--
-- Name: dossier_contributions fk_rails_b2242c594b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_contributions
    ADD CONSTRAINT fk_rails_b2242c594b FOREIGN KEY (event_id) REFERENCES public.dossier_organisations(id);


--
-- Name: people fk_rails_b39dcee1e8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.people
    ADD CONSTRAINT fk_rails_b39dcee1e8 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: app_permissions fk_rails_b3c7d3a776; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_permissions
    ADD CONSTRAINT fk_rails_b3c7d3a776 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: solid_queue_batch_executions fk_rails_bc9f981155; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batch_executions
    ADD CONSTRAINT fk_rails_bc9f981155 FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: dossier_engagements fk_rails_c2add52167; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_engagements
    ADD CONSTRAINT fk_rails_c2add52167 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: event_people fk_rails_c2cdc05600; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.event_people
    ADD CONSTRAINT fk_rails_c2cdc05600 FOREIGN KEY (event_id) REFERENCES public.events(id);


--
-- Name: active_storage_attachments fk_rails_c3b3935057; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT fk_rails_c3b3935057 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: solid_queue_scheduled_executions fk_rails_c4316f352d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_scheduled_executions
    ADD CONSTRAINT fk_rails_c4316f352d FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: dossier_credentials fk_rails_c579a9abb5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credentials
    ADD CONSTRAINT fk_rails_c579a9abb5 FOREIGN KEY (assignment_id) REFERENCES public.dossier_assignments(id);


--
-- Name: dossier_credential_skills fk_rails_c8757a2d36; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_credential_skills
    ADD CONSTRAINT fk_rails_c8757a2d36 FOREIGN KEY (skill_id) REFERENCES public.dossier_skills(id);


--
-- Name: recipe_food_types fk_rails_ce075da4d1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipe_food_types
    ADD CONSTRAINT fk_rails_ce075da4d1 FOREIGN KEY (recipe_id) REFERENCES public.recipes(id);


--
-- Name: dossier_colleagues fk_rails_d0494ad075; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_colleagues
    ADD CONSTRAINT fk_rails_d0494ad075 FOREIGN KEY (assignment_id) REFERENCES public.dossier_assignments(id) ON DELETE CASCADE;


--
-- Name: person_social_media_accounts fk_rails_d080d7498f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.person_social_media_accounts
    ADD CONSTRAINT fk_rails_d080d7498f FOREIGN KEY (social_media_platform_id) REFERENCES public.social_media_platforms(id);


--
-- Name: person_mutes fk_rails_d39bef10ba; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.person_mutes
    ADD CONSTRAINT fk_rails_d39bef10ba FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: contacts fk_rails_d54e5dfe48; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts
    ADD CONSTRAINT fk_rails_d54e5dfe48 FOREIGN KEY (contact_id) REFERENCES public.users(id);


--
-- Name: ingredients fk_rails_dad1c533ad; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ingredients
    ADD CONSTRAINT fk_rails_dad1c533ad FOREIGN KEY (ingredient_section_id) REFERENCES public.ingredient_sections(id);


--
-- Name: dossier_contribution_skills fk_rails_dcd0724d75; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_contribution_skills
    ADD CONSTRAINT fk_rails_dcd0724d75 FOREIGN KEY (contribution_id) REFERENCES public.dossier_contributions(id);


--
-- Name: dossier_assignments fk_rails_e016043032; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignments
    ADD CONSTRAINT fk_rails_e016043032 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_skills fk_rails_e2823c0a1f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_skills
    ADD CONSTRAINT fk_rails_e2823c0a1f FOREIGN KEY (vendor_id) REFERENCES public.dossier_organisations(id);


--
-- Name: recipe_cuisines fk_rails_e3a7342ca7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.recipe_cuisines
    ADD CONSTRAINT fk_rails_e3a7342ca7 FOREIGN KEY (cuisine_id) REFERENCES public.cuisines(id);


--
-- Name: dossier_skill_categories fk_rails_e472873bf3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_skill_categories
    ADD CONSTRAINT fk_rails_e472873bf3 FOREIGN KEY (parent_id) REFERENCES public.dossier_skill_categories(id);


--
-- Name: dossier_assignment_skills fk_rails_e6bc83a201; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignment_skills
    ADD CONSTRAINT fk_rails_e6bc83a201 FOREIGN KEY (assignment_id) REFERENCES public.dossier_assignments(id);


--
-- Name: dossier_profiles fk_rails_e7c9b3aaae; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_profiles
    ADD CONSTRAINT fk_rails_e7c9b3aaae FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: dossier_achievements fk_rails_ecf7306736; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_achievements
    ADD CONSTRAINT fk_rails_ecf7306736 FOREIGN KEY (assignment_id) REFERENCES public.dossier_assignments(id);


--
-- Name: dossier_assignment_partners fk_rails_f230f75f75; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignment_partners
    ADD CONSTRAINT fk_rails_f230f75f75 FOREIGN KEY (organisation_id) REFERENCES public.dossier_organisations(id);


--
-- Name: dossier_assignments fk_rails_f467ade37e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_assignments
    ADD CONSTRAINT fk_rails_f467ade37e FOREIGN KEY (client_id) REFERENCES public.dossier_organisations(id);


--
-- Name: dossier_profiles fk_rails_f79b597d86; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_profiles
    ADD CONSTRAINT fk_rails_f79b597d86 FOREIGN KEY (location_id) REFERENCES public.dossier_locations(id);


--
-- Name: dossier_achievement_skills fk_rails_f9578f34ed; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dossier_achievement_skills
    ADD CONSTRAINT fk_rails_f9578f34ed FOREIGN KEY (skill_id) REFERENCES public.dossier_skills(id);


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261223230311'),
('20261223214041'),
('20261223205215'),
('20261223205213'),
('20261223205211'),
('20261219210413'),
('20261218231138'),
('20261119120000'),
('20261119100000'),
('20261114100000'),
('20261114090000'),
('20261113090000'),
('20261112090000'),
('20261111150000'),
('20261111120000'),
('20261111090000'),
('20261110194137'),
('20261110022133'),
('20261109213744'),
('20261109213122'),
('20261107120000'),
('20261106140000'),
('20261106130000'),
('20261106120000'),
('20261106110000'),
('20261106100000'),
('20261106090000'),
('20261105200000'),
('20261105090000'),
('20261104090000'),
('20261103090000'),
('20261102090000'),
('20261031090000'),
('20261030062938'),
('20261030062152'),
('20261030061503'),
('20261030060542'),
('20261012080528'),
('20261011114916'),
('20261011114915'),
('20261011114134'),
('20261011085214'),
('20261011085213'),
('20261011085211'),
('20261011085209'),
('20261010073755'),
('20260922045836'),
('20260921104820'),
('20260921073200'),
('20260920102813'),
('20260919211958'),
('20260918231600'),
('20260908215924'),
('20260908215923'),
('20260907060324'),
('20260906091422'),
('20260831105707'),
('20260831105541'),
('20260830113004'),
('20260830092142'),
('20260830080655'),
('20260830080654'),
('20260829070624'),
('20260829070623'),
('20260829070622'),
('20260826123421'),
('20260821102017'),
('20260721055911'),
('20260721055910'),
('20260721055909'),
('20260717063812'),
('20260605044713'),
('20260510060036'),
('20260426205354'),
('20260426205353'),
('20260417230032'),
('20260417070904'),
('20260417070759'),
('20260416102327'),
('20260416102227'),
('20260416102121'),
('20260414063825'),
('20260414063824'),
('20260411232511'),
('20260411212653'),
('20260411075227'),
('20260411004703'),
('20260410201051'),
('20260410200737'),
('20260326102252'),
('20260323112257'),
('20260323111902'),
('20260322080915'),
('20260322080914'),
('20260322034911');

