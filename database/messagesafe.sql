-- MessageSafe. How to load this file: README.md in the same folder.
--
-- PostgreSQL database dump
--


-- Dumped from database version 16.15
-- Dumped by pg_dump version 16.15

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

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: alembic_version; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.alembic_version (
    version_num character varying(32) NOT NULL
);


--
-- Name: audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_log (
    id integer NOT NULL,
    at timestamp with time zone DEFAULT now() NOT NULL,
    user_id integer,
    username character varying(40),
    action character varying(40) NOT NULL,
    target character varying(40),
    detail jsonb DEFAULT '{}'::jsonb NOT NULL
);


--
-- Name: audit_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_log_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_log_id_seq OWNED BY public.audit_log.id;


--
-- Name: cases; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cases (
    id integer NOT NULL,
    owner_id integer NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    sample_id character varying(10),
    run_id integer,
    msg_id character varying(20),
    text text,
    phrases jsonb NOT NULL,
    signs jsonb NOT NULL,
    language character varying(8) NOT NULL,
    level character varying(12) NOT NULL,
    score integer,
    probability double precision,
    scores jsonb NOT NULL,
    why_insufficient character varying(20),
    points integer NOT NULL,
    warned boolean NOT NULL,
    recommendation character varying(20) NOT NULL,
    model character varying(10) NOT NULL,
    low double precision NOT NULL,
    high double precision NOT NULL,
    model_version character varying(20) NOT NULL,
    ruleset_version character varying(20) NOT NULL,
    decision character varying(10) DEFAULT 'pending'::character varying NOT NULL,
    note text,
    CONSTRAINT ck_cases_decision CHECK (((decision)::text = ANY ((ARRAY['pending'::character varying, 'safe'::character varying, 'spam'::character varying, 'checking'::character varying])::text[]))),
    CONSTRAINT ck_cases_language CHECK (((language)::text = ANY ((ARRAY['en'::character varying, 'vi'::character varying, 'unknown'::character varying])::text[]))),
    CONSTRAINT ck_cases_level CHECK (((level)::text = ANY ((ARRAY['low'::character varying, 'uncertain'::character varying, 'high'::character varying, 'insufficient'::character varying])::text[]))),
    CONSTRAINT ck_cases_recommendation CHECK (((recommendation)::text = ANY ((ARRAY['no_action'::character varying, 'review'::character varying, 'verify_source'::character varying, 'caution'::character varying, 'caution_verify'::character varying])::text[])))
);


--
-- Name: cases_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.cases_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: cases_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.cases_id_seq OWNED BY public.cases.id;


--
-- Name: dataset_versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.dataset_versions (
    version character varying(40) NOT NULL,
    manifest jsonb NOT NULL
);


--
-- Name: messages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.messages (
    id character varying(20) NOT NULL,
    dataset_version character varying(40) NOT NULL,
    label character varying(4) NOT NULL,
    text text NOT NULL,
    CONSTRAINT ck_messages_label CHECK (((label)::text = ANY ((ARRAY['ham'::character varying, 'spam'::character varying])::text[])))
);


--
-- Name: model_versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.model_versions (
    version character varying(20) NOT NULL,
    dataset_version character varying(40) NOT NULL,
    default_model character varying(10) NOT NULL,
    low double precision NOT NULL,
    high double precision NOT NULL,
    report jsonb NOT NULL
);


--
-- Name: ruleset_revisions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ruleset_revisions (
    id integer NOT NULL,
    version character varying(20) NOT NULL,
    settings jsonb NOT NULL,
    note character varying(200),
    created_by integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: ruleset_revisions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ruleset_revisions_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ruleset_revisions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ruleset_revisions_id_seq OWNED BY public.ruleset_revisions.id;


--
-- Name: run_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.run_items (
    run_id integer NOT NULL,
    "position" integer NOT NULL,
    at_seconds integer NOT NULL,
    msg_id character varying(20) NOT NULL,
    language character varying(8) NOT NULL,
    level character varying(12) NOT NULL,
    score integer,
    warned boolean NOT NULL,
    points integer NOT NULL,
    signs text[] NOT NULL,
    recommendation character varying(20) NOT NULL,
    CONSTRAINT ck_run_items_language CHECK (((language)::text = ANY ((ARRAY['en'::character varying, 'vi'::character varying, 'unknown'::character varying])::text[]))),
    CONSTRAINT ck_run_items_level CHECK (((level)::text = ANY ((ARRAY['low'::character varying, 'uncertain'::character varying, 'high'::character varying, 'insufficient'::character varying])::text[]))),
    CONSTRAINT ck_run_items_recommendation CHECK (((recommendation)::text = ANY ((ARRAY['no_action'::character varying, 'review'::character varying, 'verify_source'::character varying, 'caution'::character varying, 'caution_verify'::character varying])::text[])))
);


--
-- Name: runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.runs (
    id integer NOT NULL,
    owner_id integer,
    parent_id integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    seed integer NOT NULL,
    size integer NOT NULL,
    spam_rate double precision NOT NULL,
    model character varying(10) NOT NULL,
    low double precision NOT NULL,
    high double precision NOT NULL,
    cost_missed_spam double precision NOT NULL,
    cost_false_alarm double precision NOT NULL,
    cost_manual_review double precision NOT NULL,
    model_version character varying(20) NOT NULL,
    ruleset_version character varying(20) NOT NULL,
    summary jsonb NOT NULL,
    fingerprint character varying(16) NOT NULL,
    duration_ms double precision NOT NULL,
    note text,
    CONSTRAINT ck_runs_model CHECK (((model)::text = ANY ((ARRAY['nb'::character varying, 'logreg'::character varying, 'svm'::character varying])::text[]))),
    CONSTRAINT ck_runs_thresholds CHECK ((low <= high))
);


--
-- Name: runs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.runs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: runs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.runs_id_seq OWNED BY public.runs.id;


--
-- Name: samples; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.samples (
    id character varying(10) NOT NULL,
    title character varying(120) NOT NULL,
    text text NOT NULL,
    source character varying(10) NOT NULL,
    scenario character varying(4),
    msg_id character varying(20),
    label character varying(4),
    translation text,
    CONSTRAINT ck_samples_label CHECK (((label)::text = ANY ((ARRAY['ham'::character varying, 'spam'::character varying])::text[]))),
    CONSTRAINT ck_samples_source CHECK (((source)::text = ANY ((ARRAY['uci_test'::character varying, 'made_up'::character varying])::text[])))
);


--
-- Name: sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sessions (
    id character varying(32) NOT NULL,
    user_id integer NOT NULL,
    client character varying(10) NOT NULL,
    refresh_number integer DEFAULT 1 NOT NULL,
    refreshed_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked_at timestamp with time zone,
    CONSTRAINT ck_sessions_client CHECK (((client)::text = ANY ((ARRAY['web'::character varying, 'mobile'::character varying, 'docs'::character varying])::text[])))
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id integer NOT NULL,
    username character varying(40) NOT NULL,
    name character varying(80) NOT NULL,
    role character varying(10) NOT NULL,
    password_hash text NOT NULL,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_users_role CHECK (((role)::text = ANY ((ARRAY['viewer'::character varying, 'analyst'::character varying, 'admin'::character varying])::text[])))
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    AS integer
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
-- Name: audit_log id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log ALTER COLUMN id SET DEFAULT nextval('public.audit_log_id_seq'::regclass);


--
-- Name: cases id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases ALTER COLUMN id SET DEFAULT nextval('public.cases_id_seq'::regclass);


--
-- Name: ruleset_revisions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ruleset_revisions ALTER COLUMN id SET DEFAULT nextval('public.ruleset_revisions_id_seq'::regclass);


--
-- Name: runs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.runs ALTER COLUMN id SET DEFAULT nextval('public.runs_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Data for Name: alembic_version; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.alembic_version (version_num) VALUES
	('0002');


--
-- Data for Name: audit_log; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: cases; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: dataset_versions; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.dataset_versions (version, manifest) VALUES
	('uci-sms-v1', '{"split": {"seed": 42, "test": {"spam": 119, "messages": 1019}, "train": {"spam": 359, "messages": 3058}, "method": "StratifiedGroupKFold by content cluster, 60/20/20", "validation": {"spam": 119, "messages": 1019}}, "source": {"file": "https://archive.ics.uci.edu/static/public/228/sms+spam+collection.zip", "name": "UCI SMS Spam Collection", "page": "https://archive.ics.uci.edu/dataset/228/sms+spam+collection", "sha256": "1587ea43e58e82b14ff1f5425c88e17f8496bfcdb67a583dbff9eefaf9963ce3", "license": "CC BY 4.0", "citation": "Almeida, T. & Hidalgo, J. (2011). SMS Spam Collection [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5CC84"}, "quality": {"ham": 4827, "rows": 5574, "spam": 747, "unique_rows": 5096, "unique_spam": 597, "median_length": {"ham": 52.0, "spam": 149.0}, "exact_duplicates": 403, "percent_containing": {"ham": {"url": 0.3, "code": 0.0, "email": 0.0, "money": 0.3, "phone": 0.1}, "spam": {"url": 18.2, "code": 33.5, "email": 0.8, "money": 53.3, "phone": 55.4}}, "empty_after_normalization": 2, "texts_with_conflicting_labels": 0, "anonymization_placeholder_rows": {"ham": 236, "spam": 0}, "duplicates_after_normalization": 477}, "label_meaning": "ham = legitimate message, spam = unwanted message. These are NOT fraud labels.", "dataset_version": "uci-sms-v1", "near_duplicates": {"clusters": 4548, "largest_cluster": 26, "cosine_threshold": 0.6, "spam_in_shared_clusters": 300, "messages_in_shared_clusters": 787}}');


--
-- Data for Name: messages; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-0001', 'uci-sms-v1', 'ham', 'Go until jurong point, crazy.. Available only in bugis n great world la e buffet... Cine there got amore wat...'),
	('UCI-0002', 'uci-sms-v1', 'ham', 'Ok lar... Joking wif u oni...'),
	('UCI-0005', 'uci-sms-v1', 'ham', 'Nah I don''t think he goes to usf, he lives around here though'),
	('UCI-0016', 'uci-sms-v1', 'spam', 'XXXMobileMovieClub: To use your credit, click the WAP link in the next txt message or click here>> [LINK] [LINK]?n=QJKGIGHJJGCBL'),
	('UCI-0019', 'uci-sms-v1', 'ham', 'Fine if that''s the way u feel. That''s the way its gota b'),
	('UCI-0022', 'uci-sms-v1', 'ham', 'I''m going to try for 2 months ha ha only joking'),
	('UCI-0028', 'uci-sms-v1', 'ham', 'Did you catch the bus ? Are you frying an egg ? Did you make a tea? Are you eating your mom''s left over dinner ? Do you feel my Love ?'),
	('UCI-0030', 'uci-sms-v1', 'ham', 'Ahhh. Work. I vaguely remember that! What does it feel like? Lol'),
	('UCI-0033', 'uci-sms-v1', 'ham', 'K tell me anything about you.'),
	('UCI-0035', 'uci-sms-v1', 'spam', 'Thanks for your subscription to Ringtone UK your mobile will be charged £5/month Please confirm by replying YES or NO. If you reply NO you will not be charged'),
	('UCI-0038', 'uci-sms-v1', 'ham', 'I see the letter B on my car'),
	('UCI-0039', 'uci-sms-v1', 'ham', 'Anything lor... U decide...'),
	('UCI-0040', 'uci-sms-v1', 'ham', 'Hello! How''s you and how did saturday go? I was just texting to see if you''d decided to do anything tomo. Not that i''m trying to invite myself or anything!'),
	('UCI-0049', 'uci-sms-v1', 'ham', 'Yeah hopefully, if tyler can''t do it I could maybe ask around a bit'),
	('UCI-0064', 'uci-sms-v1', 'ham', 'Sorry my roommates took forever, it ok if I come by now?'),
	('UCI-0068', 'uci-sms-v1', 'spam', 'Urgent UR awarded a complimentary trip to EuroDisinc Trav, Aco&Entry41 Or £1000. To claim txt DIS to [CODE] 18+6*£1.50(moreFrmMob. ShrAcomOrSglSuplt)10, LS1 3AJ'),
	('UCI-0070', 'uci-sms-v1', 'ham', 'I plane to give on this month end.'),
	('UCI-0072', 'uci-sms-v1', 'ham', 'Finished class where are you.'),
	('UCI-0078', 'uci-sms-v1', 'ham', 'I like you peoples very much:) but am very shy pa.'),
	('UCI-0082', 'uci-sms-v1', 'ham', 'K. Did you call me just now ah?'),
	('UCI-0090', 'uci-sms-v1', 'ham', 'Ela kano.,il download, come wen ur free..'),
	('UCI-0094', 'uci-sms-v1', 'spam', 'Please call our customer service representative on [PHONE] between 10am-9pm as you have WON a guaranteed £1000 cash or £5000 prize!'),
	('UCI-0101', 'uci-sms-v1', 'ham', 'Please don''t text me anymore. I have nothing else to say.'),
	('UCI-0114', 'uci-sms-v1', 'ham', 'I''m ok wif it cos i like 2 try new things. But i scared u dun like mah. Cos u said not too loud.'),
	('UCI-0120', 'uci-sms-v1', 'ham', 'Hmm...my uncle just informed me that he''s paying the school directly. So pls buy food.'),
	('UCI-0121', 'uci-sms-v1', 'spam', 'PRIVATE! Your [NUMBER] Account Statement for [PHONE] shows 786 unredeemed Bonus Points. To claim call [PHONE] Identifier Code: [CODE] Expires'),
	('UCI-0125', 'uci-sms-v1', 'ham', 'I am going to sao mu today. Will be done only at 12'),
	('UCI-0126', 'uci-sms-v1', 'ham', 'Ü predict wat time ü''ll finish buying?'),
	('UCI-0128', 'uci-sms-v1', 'ham', 'Just so that you know,yetunde hasn''t sent money yet. I just sent her a text not to bother sending. So its over, you dont have to involve yourself in anything. I shouldn''t have imposed anything on you in the first place so for that, i apologise.'),
	('UCI-0129', 'uci-sms-v1', 'ham', 'Are you there in room.'),
	('UCI-0140', 'uci-sms-v1', 'spam', 'You''ll not rcv any more msgs from the chat svc. For FREE Hardcore services text GO to: [CODE] If u get nothing u must Age Verify with yr network & try again'),
	('UCI-0145', 'uci-sms-v1', 'ham', 'I know you are. Can you pls open the back?'),
	('UCI-0146', 'uci-sms-v1', 'ham', 'Yes see ya not on the dot'),
	('UCI-0148', 'uci-sms-v1', 'spam', 'FreeMsg Why haven''t you replied to my text? I''m Randy, sexy, female and live local. Luv to hear from u. Netcollex Ltd 08700621170150p per msg reply Stop to end'),
	('UCI-0154', 'uci-sms-v1', 'ham', 'Ok... Ur typical reply...'),
	('UCI-0165', 'uci-sms-v1', 'spam', '-PLS STOP bootydelious (32/F) is inviting you to be her friend. Reply YES-434 or NO-434 See her: [LINK] STOP? Send STOP FRND to [CODE]'),
	('UCI-0166', 'uci-sms-v1', 'spam', 'BangBabes Ur order is on the way. U SHOULD receive a Service Msg 2 download UR content. If U do not, GoTo wap. bangb. tv on UR mobile internet/service menu'),
	('UCI-0167', 'uci-sms-v1', 'ham', 'I place all ur points on e cultures module already.'),
	('UCI-0173', 'uci-sms-v1', 'ham', 'Hmmm.. Thk sure got time to hop ard... Ya, can go 4 free abt... Muz call u to discuss liao...'),
	('UCI-0180', 'uci-sms-v1', 'ham', 'Text her. If she doesnt reply let me know so i can have her log in'),
	('UCI-0188', 'uci-sms-v1', 'ham', 'Haha awesome, be there in a minute'),
	('UCI-0189', 'uci-sms-v1', 'spam', 'Please call our customer service representative on FREEPHONE [PHONE] between 9am-11pm as you have WON a guaranteed £1000 cash or £5000 prize!'),
	('UCI-0198', 'uci-sms-v1', 'ham', 'Did u got that persons story'),
	('UCI-0199', 'uci-sms-v1', 'ham', 'is your hamster dead? Hey so tmr i meet you at 1pm orchard mrt?'),
	('UCI-0205', 'uci-sms-v1', 'ham', 'Goodmorning sleeping ga.'),
	('UCI-0211', 'uci-sms-v1', 'ham', 'Both :) i shoot big loads so get ready!'),
	('UCI-0226', 'uci-sms-v1', 'spam', '500 New Mobiles from [NUMBER], MUST GO! Txt: NOKIA to No: [CODE] & collect yours today!From ONLY £1 [LINK] 2optout 087187262701.50gbp/mtmsg18'),
	('UCI-0228', 'uci-sms-v1', 'spam', 'Will u meet ur dream partner soon? Is ur career off 2 a flyng start? 2 find out free, txt HORO followed by ur star sign, e. g. HORO ARIES'),
	('UCI-0233', 'uci-sms-v1', 'ham', 'Dear we are going to our rubber place'),
	('UCI-0235', 'uci-sms-v1', 'ham', 'Yes:)here tv is always available in work place..'),
	('UCI-0237', 'uci-sms-v1', 'ham', 'I have printed it oh. So <#> come upstairs'),
	('UCI-0247', 'uci-sms-v1', 'ham', 'Too late. I said i have the website. I didn''t i have or dont have the slippers'),
	('UCI-0255', 'uci-sms-v1', 'ham', 'Ups which is 3days also, and the shipping company that takes 2wks. The other way is usps which takes a week but when it gets to lag you may have to bribe nipost to get your stuff.'),
	('UCI-0264', 'uci-sms-v1', 'ham', 'MY NO. IN LUTON [PHONE] RING ME IF UR AROUND! H*'),
	('UCI-0265', 'uci-sms-v1', 'spam', 'Hey I am really horny want to chat or see me naked text hot to [CODE] text charged at 150pm to unsubscribe text stop [CODE]'),
	('UCI-0270', 'uci-sms-v1', 'ham', 'The evo. I just had to download flash. Jealous?'),
	('UCI-0274', 'uci-sms-v1', 'spam', 'HMV BONUS SPECIAL 500 pounds of genuine HMV vouchers to be won. Just answer 4 easy questions. Play Now! Send HMV to [CODE] More info:[LINK]'),
	('UCI-0276', 'uci-sms-v1', 'ham', 'No objection. My bf not coming.'),
	('UCI-0284', 'uci-sms-v1', 'ham', 'Ok. I asked for money how far'),
	('UCI-0287', 'uci-sms-v1', 'ham', 'K, I might come by tonight then if my class lets out early'),
	('UCI-0297', 'uci-sms-v1', 'spam', 'T-Mobile customer you may now claim your FREE CAMERA PHONE upgrade & a pay & go sim card for your loyalty. Call on [PHONE].Offer ends 28thFeb.T&C''s apply'),
	('UCI-0300', 'uci-sms-v1', 'ham', 'I cant pick the phone right now. Pls send a message'),
	('UCI-0301', 'uci-sms-v1', 'ham', 'Need a coffee run tomo?Can''t believe it''s that time of week already'),
	('UCI-0302', 'uci-sms-v1', 'ham', 'Awesome, I remember the last time we got somebody high for the first time with diesel :V'),
	('UCI-0307', 'uci-sms-v1', 'ham', 'Yup... From what i remb... I think should be can book...'),
	('UCI-0315', 'uci-sms-v1', 'ham', 'Hi the way I was with u 2day, is the normal way&this is the real me. UR unique&I hope I know u 4 the rest of mylife. Hope u find wot was lost.'),
	('UCI-0334', 'uci-sms-v1', 'spam', 'Call Germany for only 1 pence per minute! Call from a fixed line via access number [PHONE]. No prepayment. Direct access!'),
	('UCI-0341', 'uci-sms-v1', 'ham', 'U calling me right? Call my hand phone...'),
	('UCI-0345', 'uci-sms-v1', 'ham', 'Am not interested to do like that.'),
	('UCI-0347', 'uci-sms-v1', 'ham', 'Gudnite....tc...practice going on'),
	('UCI-0353', 'uci-sms-v1', 'ham', 'If you''re not in my car in an hour and a half I''m going apeshit'),
	('UCI-0356', 'uci-sms-v1', 'ham', '<#> ISH MINUTES WAS 5 MINUTES AGO. WTF.'),
	('UCI-0364', 'uci-sms-v1', 'ham', 'Check audrey''s status right now'),
	('UCI-0368', 'uci-sms-v1', 'spam', 'Update_Now - Xmas Offer! Latest Motorola, SonyEricsson & Nokia & FREE Bluetooth! Double Mins & [NUMBER] Txt on Orange. Call MobileUpd8 on [PHONE] or call2optout/F4Q='),
	('UCI-0380', 'uci-sms-v1', 'ham', 'Keep my payasam there if rinu brings'),
	('UCI-0382', 'uci-sms-v1', 'ham', 'I guess that''s why you re worried. You must know that there''s a way the body repairs itself. And i''m quite sure you shouldn''t worry. We''ll take it slow. First the tests, they will guide when your ovulation is then just relax. Nothing you''ve said is a reason to worry but i.ll keep on followin you up.'),
	('UCI-0384', 'uci-sms-v1', 'ham', 'Hey leave it. not a big deal:-) take care.'),
	('UCI-0385', 'uci-sms-v1', 'ham', 'Hey i will be late ah... Meet you at 945+'),
	('UCI-0386', 'uci-sms-v1', 'spam', 'Double mins and txts 4 6months FREE Bluetooth on Orange. Available on Sony, Nokia Motorola phones. Call MobileUpd8 on [PHONE] or call2optout/N9DX'),
	('UCI-0395', 'uci-sms-v1', 'ham', 'Yes i think so. I am in office but my lap is in room i think thats on for the last few days. I didnt shut that down'),
	('UCI-0410', 'uci-sms-v1', 'ham', 'Headin towards busetop'),
	('UCI-0413', 'uci-sms-v1', 'ham', 'Cos i want it to be your thing'),
	('UCI-0415', 'uci-sms-v1', 'ham', 'Bring home some Wendy =D'),
	('UCI-0418', 'uci-sms-v1', 'ham', 'Alright i have a new goal now'),
	('UCI-0424', 'uci-sms-v1', 'ham', 'Siva is in hostel aha:-.'),
	('UCI-0434', 'uci-sms-v1', 'spam', 'Congrats! Nokia [NUMBER] video camera phone is your Call [PHONE] Calls cost 150ppm Ave call 3mins vary from mobiles 16+ Close [CODE] post BCM[NUMBER] Ldn WC1N3XX'),
	('UCI-0441', 'uci-sms-v1', 'ham', 'But i have to. I like to have love and arrange.'),
	('UCI-0443', 'uci-sms-v1', 'ham', 'You were supposed to wake ME up >:('),
	('UCI-0446', 'uci-sms-v1', 'ham', '"HEY HEY WERETHE MONKEESPEOPLE SAY WE MONKEYAROUND! HOWDY GORGEOUS, HOWU DOIN? FOUNDURSELF A JOBYET SAUSAGE?LOVE JEN XXX"'),
	('UCI-0448', 'uci-sms-v1', 'ham', 'Well done, blimey, exercise, yeah, i kinda remember wot that is, hmm.'),
	('UCI-0451', 'uci-sms-v1', 'ham', '10 min later k...'),
	('UCI-0461', 'uci-sms-v1', 'ham', 'Going thru a very different feeling.wavering decisions and coping up with the same is the same individual.time will heal everything i believe.'),
	('UCI-0462', 'uci-sms-v1', 'ham', 'Where did u go? My phone is gonna die you have to stay in here'),
	('UCI-0464', 'uci-sms-v1', 'spam', 'UpgrdCentre Orange customer, you may now claim your FREE CAMERA PHONE upgrade for your loyalty. Call now on [PHONE]. Offer ends 26th July. T&C''s apply. Opt-out available'),
	('UCI-0468', 'uci-sms-v1', 'ham', 'They don''t put that stuff on the roads to keep it from getting slippery over there?'),
	('UCI-0474', 'uci-sms-v1', 'ham', 'Nothing. I meant that once the money enters your account here, the bank will remove its flat rate. Someone transfered <#> to my account and <#> dollars got removed. So the banks differ and charges also differ.be sure you trust the 9ja person you are sending account details to cos...'),
	('UCI-0477', 'uci-sms-v1', 'ham', 'Ok I''m gonna head up to usf in like fifteen minutes'),
	('UCI-0485', 'uci-sms-v1', 'ham', 'Thank you baby! I cant wait to taste the real thing...'),
	('UCI-0495', 'uci-sms-v1', 'ham', 'What class of <#> reunion?'),
	('UCI-0497', 'uci-sms-v1', 'ham', 'Got meh... When?');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-0499', 'uci-sms-v1', 'ham', 'Some of them told accenture is not confirm. Is it true.'),
	('UCI-0501', 'uci-sms-v1', 'ham', 'Dear i have reache room'),
	('UCI-0502', 'uci-sms-v1', 'ham', 'Fighting with the world is easy, u either win or lose bt fightng with some1 who is close to u is dificult if u lose - u lose if u win - u still lose.'),
	('UCI-0512', 'uci-sms-v1', 'ham', '8 at the latest, g''s still there if you can scrounge up some ammo and want to give the new ak a try'),
	('UCI-0516', 'uci-sms-v1', 'spam', 'You are guaranteed the latest Nokia Phone, a 40GB iPod MP3 player or a £500 prize! Txt word: COLLECT to No: [CODE]! IBHltd LdnW15H 150p/Mtmsgrcvd18+'),
	('UCI-0532', 'uci-sms-v1', 'spam', 'PRIVATE! Your [NUMBER] Account Statement for [PHONE] shows 800 un-redeemed S.I.M. points. Call [PHONE] Identifier Code [CODE] Expires [NUMBER]'),
	('UCI-0536', 'uci-sms-v1', 'ham', 'I''ve not called you in a while. This is hoping it was l8r malaria and that you know that we miss you guys. I miss Bani big, so pls give her my love especially. Have a great day.'),
	('UCI-0538', 'uci-sms-v1', 'ham', 'Probably gonna be here for a while, see you later tonight <)'),
	('UCI-0541', 'uci-sms-v1', 'ham', 'I am in tirupur da, once you started from office call me.'),
	('UCI-0547', 'uci-sms-v1', 'ham', 'Then any special there?'),
	('UCI-0561', 'uci-sms-v1', 'ham', 'Aiyo... U always c our ex one... I dunno abt mei, she haven reply... First time u reply so fast... Y so lucky not workin huh, got bao by ur sugardad ah...gee..'),
	('UCI-0568', 'uci-sms-v1', 'ham', 'Oooh bed ridden ey? What are YOU thinking of?'),
	('UCI-0576', 'uci-sms-v1', 'ham', 'Nope i waiting in sch 4 daddy...'),
	('UCI-0578', 'uci-sms-v1', 'ham', 'I''m tired of arguing with you about this week after week. Do what you want and from now on, i''ll do the same.'),
	('UCI-0581', 'uci-sms-v1', 'ham', 'Arngd marriage is while u r walkin unfortuntly a snake bites u. bt love marriage is dancing in frnt of d snake & sayin Bite me, bite me.'),
	('UCI-0587', 'uci-sms-v1', 'ham', 'Tell them u have a headache and just want to use 1 hour of sick time.'),
	('UCI-0588', 'uci-sms-v1', 'ham', 'I dun thk i''ll quit yet... Hmmm, can go jazz ? Yogasana oso can... We can go meet em after our lessons den...'),
	('UCI-0596', 'uci-sms-v1', 'ham', 'I met you as a stranger and choose you as my friend. As long as the world stands, our friendship never ends. Lets be Friends forever!!! Gud nitz...'),
	('UCI-0600', 'uci-sms-v1', 'ham', 'Will do. Was exhausted on train this morning. Too much wine and pie. You sleep well too'),
	('UCI-0617', 'uci-sms-v1', 'ham', '"Happy valentines day" I know its early but i have hundreds of handsomes and beauties to wish. So i thought to finish off aunties and uncles 1st...'),
	('UCI-0622', 'uci-sms-v1', 'ham', 'Dear we got <#> dollars hi hi'),
	('UCI-0635', 'uci-sms-v1', 'ham', 'Got it. Seventeen pounds for seven hundred ml – hope ok.'),
	('UCI-0638', 'uci-sms-v1', 'ham', 'Sweetheart, hope you are not having that kind of day! Have one with loads of reasons to smile. Biola'),
	('UCI-0648', 'uci-sms-v1', 'ham', 'Do you mind if I ask what happened? You dont have to say if it is uncomfortable.'),
	('UCI-0649', 'uci-sms-v1', 'spam', 'PRIVATE! Your [NUMBER] Account Statement for shows 800 un-redeemed S. I. M. points. Call [PHONE] Identifier Code: [CODE] Expires [NUMBER]'),
	('UCI-0652', 'uci-sms-v1', 'ham', 'Thats cool! Sometimes slow and gentle. Sonetimes rough and hard :)'),
	('UCI-0670', 'uci-sms-v1', 'ham', 'Have a good evening! Ttyl'),
	('UCI-0676', 'uci-sms-v1', 'ham', 'I''ve got <#> , any way I could pick up?'),
	('UCI-0680', 'uci-sms-v1', 'ham', 'Cause I''m not freaky lol'),
	('UCI-0682', 'uci-sms-v1', 'ham', 'What is this ''hex'' place you talk of? Explain!'),
	('UCI-0694', 'uci-sms-v1', 'ham', 'My sister in law, hope you are having a great month. Just saying hey. Abiola'),
	('UCI-0710', 'uci-sms-v1', 'spam', 'To review and KEEP the fantastic Nokia N-Gage game deck with Club Nokia, go 2 [LINK] unsubscribe from alerts reply with the word OUT'),
	('UCI-0713', 'uci-sms-v1', 'ham', 'It just seems like weird timing that the night that all you and g want is for me to come smoke is the same day as when a shitstorm is attributed to me always coming over and making everyone smoke'),
	('UCI-0716', 'uci-sms-v1', 'ham', 'He also knows about lunch menu only da. . I know'),
	('UCI-0717', 'uci-sms-v1', 'ham', 'When i have stuff to sell i.ll tell you'),
	('UCI-0720', 'uci-sms-v1', 'spam', 'You have WON a guaranteed £1000 cash or a £2000 prize. To claim yr prize call our customer service representative on [PHONE] between 10am-7pm'),
	('UCI-0721', 'uci-sms-v1', 'ham', 'Macha dont feel upset.i can assume your mindset.believe me one evening with me and i have some wonderful plans for both of us.LET LIFE BEGIN AGAIN.call me anytime'),
	('UCI-0722', 'uci-sms-v1', 'ham', 'Oh is it? Send me the address'),
	('UCI-0733', 'uci-sms-v1', 'ham', 'No he didn''t. Spring is coming early yay!'),
	('UCI-0736', 'uci-sms-v1', 'ham', 'Leaving to qatar tonite in search of an opportunity.all went fast.pls add me in ur prayers dear.Rakhesh'),
	('UCI-0739', 'uci-sms-v1', 'spam', 'Hi. Customer Loyalty Offer:The NEW Nokia[NUMBER] Mobile from ONLY £10 at TXTAUCTION! Txt word: START to No: [CODE] & get yours Now! 4T&Ctxt TC 150p/MTmsg'),
	('UCI-0742', 'uci-sms-v1', 'ham', 'Yes i will be there. Glad you made it.'),
	('UCI-0743', 'uci-sms-v1', 'ham', 'Do well :)all will for little time. Thing of good times ahead:'),
	('UCI-0754', 'uci-sms-v1', 'ham', 'Dont gimme that lip caveboy'),
	('UCI-0756', 'uci-sms-v1', 'ham', 'Realy sorry-i don''t recognise this number and am now confused :) who r u please?!'),
	('UCI-0767', 'uci-sms-v1', 'spam', 'UR awarded a City Break and could WIN a £200 Summer Shopping spree every WK. Txt STORE to [CODE] . SkilGme. TsCs[NUMBER]Winawk!Age16 £1.50perWKsub'),
	('UCI-0768', 'uci-sms-v1', 'ham', 'I''m nt goin, got somethin on, unless they meetin 4 dinner lor... Haha, i wonder who will go tis time...'),
	('UCI-0780', 'uci-sms-v1', 'ham', 'Happy New year my dear brother. I really do miss you. Just got your number and decided to send you this text wishing you only happiness. Abiola'),
	('UCI-0783', 'uci-sms-v1', 'ham', 'Hmmm ... I thought we said 2 hours slave, not 3 ... You are late ... How should I punish you ?'),
	('UCI-0790', 'uci-sms-v1', 'spam', '5 Free Top Polyphonic Tones call [PHONE], National Rate. Get a toppoly tune sent every week, just text SUBPOLY to [CODE], £3 per pole. UnSub [PHONE].'),
	('UCI-0798', 'uci-sms-v1', 'spam', 'Orange customer, you may now claim your FREE CAMERA PHONE upgrade for your loyalty. Call now on [PHONE]. Offer ends 14thMarch. T&C''s apply. Opt-out availa'),
	('UCI-0799', 'uci-sms-v1', 'ham', '"Petey boy whereare you me and all your friendsare in theKingshead come down if you canlove Nic"'),
	('UCI-0801', 'uci-sms-v1', 'ham', '"Gimme a few" was <#> minutes ago'),
	('UCI-0803', 'uci-sms-v1', 'ham', 'Appt is at <TIME> am. Not my fault u don''t listen. I told u twice'),
	('UCI-0810', 'uci-sms-v1', 'ham', 'I am taking half day leave bec i am not well'),
	('UCI-0818', 'uci-sms-v1', 'ham', 'He has lots of used ones babe, but the model doesn''t help. Youi have to bring it over and he''ll match it up'),
	('UCI-0819', 'uci-sms-v1', 'ham', 'Also are you bringing galileo or dobby'),
	('UCI-0821', 'uci-sms-v1', 'ham', '"BOO BABE! U ENJOYIN YOURJOB? U SEEMED 2 B GETTIN ON WELL HUNNY!HOPE URE OK?TAKE CARE & I''LLSPEAK 2U SOONLOTS OF LOVEME XXXX."'),
	('UCI-0822', 'uci-sms-v1', 'ham', 'Good afternoon starshine! How''s my boytoy? Does he crave me yet? Ache to fuck me ? *sips cappuccino* I miss you babe *teasing kiss*'),
	('UCI-0823', 'uci-sms-v1', 'ham', 'On the road so cant txt'),
	('UCI-0827', 'uci-sms-v1', 'ham', 'Hmm .. Bits and pieces lol ... *sighs* ...'),
	('UCI-0828', 'uci-sms-v1', 'ham', 'Hahaha..use your brain dear'),
	('UCI-0842', 'uci-sms-v1', 'ham', 'I luv u soo much u don''t understand how special u r 2 me ring u 2morrow luv u xxx'),
	('UCI-0848', 'uci-sms-v1', 'ham', 'My stomach has been thru so much trauma I swear I just can''t eat. I better lose weight.'),
	('UCI-0853', 'uci-sms-v1', 'ham', 'I am real, baby! I want to bring out your inner tigress...'),
	('UCI-0854', 'uci-sms-v1', 'ham', 'No da if you run that it activate the full version da.'),
	('UCI-0863', 'uci-sms-v1', 'ham', 'Your brother is a genius'),
	('UCI-0866', 'uci-sms-v1', 'ham', 'Dude ive been seeing a lotta corvettes lately'),
	('UCI-0868', 'uci-sms-v1', 'ham', 'Same here, but I consider walls and bunkers and shit important just because I never play on peaceful but I guess your place is high enough that it don''t matter'),
	('UCI-0869', 'uci-sms-v1', 'spam', 'PRIVATE! Your [NUMBER] Account Statement for [CODE] XXXXXX shows 800 un-redeemed S. I. M. points. Call [PHONE] Identifier Code: [CODE] Expires [NUMBER]'),
	('UCI-0877', 'uci-sms-v1', 'spam', 'Shop till u Drop, IS IT YOU, either 10K, 5K, £500 Cash or £100 Travel voucher, Call now, [PHONE]. NTT PO Box CR[NUMBER]BT fixedline Cost 150ppm mobile vary'),
	('UCI-0887', 'uci-sms-v1', 'ham', 'Gibbs unsold.mike hussey'),
	('UCI-0888', 'uci-sms-v1', 'ham', 'I like to talk pa but am not able to. I dont know y.'),
	('UCI-0894', 'uci-sms-v1', 'ham', 'Nutter. Cutter. Ctter. Cttergg. Cttargg. Ctargg. Ctagg. ie you'),
	('UCI-0897', 'uci-sms-v1', 'ham', 'Superb Thought- "Be grateful that u dont have everything u want. That means u still have an opportunity to be happier tomorrow than u are today.":-)'),
	('UCI-0898', 'uci-sms-v1', 'ham', 'Hope you are having a good week. Just checking in'),
	('UCI-0902', 'uci-sms-v1', 'ham', 'Probably money worries. Things are coming due and i have several outstanding invoices for work i did two and three months ago.'),
	('UCI-0906', 'uci-sms-v1', 'ham', 'We''re all getting worried over here, derek and taylor have already assumed the worst'),
	('UCI-0921', 'uci-sms-v1', 'ham', 'Dont talk to him ever ok its my word.'),
	('UCI-0924', 'uci-sms-v1', 'ham', 'It shall be fine. I have avalarr now. Will hollalater'),
	('UCI-0946', 'uci-sms-v1', 'ham', 'I sent my scores to sophas and i had to do secondary application for a few schools. I think if you are thinking of applying, do a research on cost also. Contact joke ogunrinde, her school is one me the less expensive ones'),
	('UCI-0954', 'uci-sms-v1', 'ham', 'Beautiful Truth against Gravity.. Read carefully: "Our heart feels light when someone is in it.. But it feels very heavy when someone leaves it.." GOOD NIGHT'),
	('UCI-0962', 'uci-sms-v1', 'ham', 'U sure u can''t take any sick time?'),
	('UCI-0968', 'uci-sms-v1', 'ham', 'I am not sure about night menu. . . I know only about noon menu'),
	('UCI-0970', 'uci-sms-v1', 'ham', 'Are you willing to go for aptitude class.'),
	('UCI-0976', 'uci-sms-v1', 'ham', 'Eh u send wrongly lar...'),
	('UCI-0978', 'uci-sms-v1', 'ham', 'Ok i shall talk to him'),
	('UCI-0979', 'uci-sms-v1', 'ham', 'Dont hesitate. You know this is the second time she has had weakness like that. So keep i notebook of what she eat and did the day before or if anything changed the day before so that we can be sure its nothing'),
	('UCI-0986', 'uci-sms-v1', 'ham', 'Yo guess what I just dropped'),
	('UCI-0994', 'uci-sms-v1', 'ham', 'Up to ü... Ü wan come then come lor... But i din c any stripes skirt...'),
	('UCI-0999', 'uci-sms-v1', 'ham', 'Not a lot has happened here. Feels very quiet. Beth is at her aunts and charlie is working lots. Just me and helen in at the mo. How have you been?'),
	('UCI-1005', 'uci-sms-v1', 'ham', '<#> am I think? Should say on syllabus'),
	('UCI-1006', 'uci-sms-v1', 'ham', 'Umma. Did she say anything'),
	('UCI-1008', 'uci-sms-v1', 'spam', 'Panasonic & BluetoothHdset FREE. Nokia FREE. Motorola FREE & DoubleMins & DoubleTxt on Orange contract. Call MobileUpd8 on [PHONE] or call 2optout'),
	('UCI-1017', 'uci-sms-v1', 'ham', 'Dear,regret i cudnt pick call.drove down frm ctla now at cochin home.left mobile in car..ente style ishtamayoo?happy bakrid!'),
	('UCI-1019', 'uci-sms-v1', 'ham', 'Shall i send that exe to your mail id.'),
	('UCI-1027', 'uci-sms-v1', 'ham', 'I have a sore throat. It''s scratches when I talk'),
	('UCI-1030', 'uci-sms-v1', 'ham', 'Lol you forgot it eh ? Yes, I''ll bring it in babe'),
	('UCI-1040', 'uci-sms-v1', 'ham', 'Edison has rightly said, "A fool can ask more questions than a wise man can answer" Now you know why all of us are speechless during ViVa.. GM,GN,GE,GNT:-)'),
	('UCI-1047', 'uci-sms-v1', 'ham', 'Come round, it''s .');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-1054', 'uci-sms-v1', 'ham', 'I got another job! The one at the hospital doing data analysis or something, starts on monday! Not sure when my thesis will got finished'),
	('UCI-1056', 'uci-sms-v1', 'ham', 'HIYA COMIN 2 BRISTOL 1 ST WEEK IN APRIL. LES GOT OFF + RUDI ON NEW YRS EVE BUT I WAS SNORING.THEY WERE DRUNK! U BAK AT COLLEGE YET? MY WORK SENDS INK 2 BATH.'),
	('UCI-1061', 'uci-sms-v1', 'spam', 'EASTENDERS TV Quiz. What FLOWER does DOT compare herself to? D= VIOLET E= TULIP F= LILY txt D E or F to [CODE] NOW 4 chance 2 WIN £100 Cash WKENT/150P16+'),
	('UCI-1071', 'uci-sms-v1', 'ham', 'Jus finish bathing...'),
	('UCI-1076', 'uci-sms-v1', 'ham', 'Aight ill get on fb in a couple minutes'),
	('UCI-1089', 'uci-sms-v1', 'ham', 'You can never do NOTHING'),
	('UCI-1091', 'uci-sms-v1', 'ham', 'Goodmorning today i am late for <DECIMAL> min.'),
	('UCI-1097', 'uci-sms-v1', 'ham', 'Ryder unsold.now gibbs.'),
	('UCI-1100', 'uci-sms-v1', 'ham', 'NO GIFTS!! You trying to get me to throw myself off a cliff or something?'),
	('UCI-1101', 'uci-sms-v1', 'ham', 'Been up to ne thing interesting. Did you have a good birthday? When are u wrking nxt? I started uni today.'),
	('UCI-1108', 'uci-sms-v1', 'ham', 'Good afternoon, my love. How goes your day ? What are you up to ? I woke early and am online waiting for you ... Hmmm ... Italian boy is online I see . *grins*'),
	('UCI-1111', 'uci-sms-v1', 'ham', 'S s..first time..dhoni rocks...'),
	('UCI-1112', 'uci-sms-v1', 'ham', 'Ok ill tell the company'),
	('UCI-1114', 'uci-sms-v1', 'ham', 'So that means you still think of teju'),
	('UCI-1115', 'uci-sms-v1', 'ham', 'No I''m good for the movie, is it ok if I leave in an hourish?'),
	('UCI-1122', 'uci-sms-v1', 'ham', 'Cancel cheyyamo?and get some money back?'),
	('UCI-1126', 'uci-sms-v1', 'ham', 'Aiyar sorry lor forgot 2 tell u...'),
	('UCI-1127', 'uci-sms-v1', 'spam', 'For taking part in our mobile survey yesterday! You can now have 500 texts 2 use however you wish. 2 get txts just send TXT to [CODE] T&C [LINK] 1.50p'),
	('UCI-1132', 'uci-sms-v1', 'ham', 'Howz pain?hope u r fine..'),
	('UCI-1137', 'uci-sms-v1', 'ham', 'K do I need a login or anything'),
	('UCI-1144', 'uci-sms-v1', 'ham', 'Have you had a good day? Mine was really busy are you up to much tomorrow night?'),
	('UCI-1184', 'uci-sms-v1', 'ham', 'K give me a sec, breaking a <#> at cstore'),
	('UCI-1189', 'uci-sms-v1', 'ham', 'There''s no point hangin on to mr not right if he''s not makin u happy'),
	('UCI-1194', 'uci-sms-v1', 'ham', 'I was up all night too worrying about this appt. It''s a shame we missed a girls night out with quizzes popcorn and you doing my hair.'),
	('UCI-1204', 'uci-sms-v1', 'ham', 'Me also da, i feel yesterday night wait til 2day night dear.'),
	('UCI-1214', 'uci-sms-v1', 'ham', 'Yo, the game almost over? Want to go to walmart soon'),
	('UCI-1220', 'uci-sms-v1', 'ham', 'K..k..i''m also fine:)when will you complete the course?'),
	('UCI-1224', 'uci-sms-v1', 'ham', 'Teach me apps da. When you come to college.'),
	('UCI-1236', 'uci-sms-v1', 'ham', '"Hello-/@drivby-:0quit edrunk sorry iff pthis makes no senrd-dnot no how ^ dancce 2 drum n basq!ihave fun 2nhite x ros xxxxxxx"'),
	('UCI-1239', 'uci-sms-v1', 'ham', 'Is ur paper in e morn or aft tmr?'),
	('UCI-1240', 'uci-sms-v1', 'ham', 'Dear relieved of westonzoyland, all going to plan this end too!'),
	('UCI-1242', 'uci-sms-v1', 'ham', 'Oh yes I can speak txt 2 u no! Hmm. Did u get email?'),
	('UCI-1248', 'uci-sms-v1', 'ham', 'I do know what u mean, is the king of not havin credit! I''m goin2bed now. Night night sweet! Only1more sleep!'),
	('UCI-1249', 'uci-sms-v1', 'ham', 'Horrible gal. Me in sch doing some stuff. How come u got mc?'),
	('UCI-3219', 'uci-sms-v1', 'ham', 'Come to mahal bus stop.. <DECIMAL>'),
	('UCI-1265', 'uci-sms-v1', 'ham', 'Ok. No wahala. Just remember that a friend in need ...'),
	('UCI-1268', 'uci-sms-v1', 'ham', '"Hey sorry I didntgive ya a a bellearlier hunny,just been in bedbut mite go 2 thepub l8tr if uwana mt up?loads a luv Jenxxx."'),
	('UCI-1273', 'uci-sms-v1', 'ham', 'If you still havent collected the dough pls let me know so i can go to the place i sent it to get the control number'),
	('UCI-1281', 'uci-sms-v1', 'ham', 'Waiting 4 my tv show 2 start lor... U leh still busy doing ur report?'),
	('UCI-1292', 'uci-sms-v1', 'ham', 'Eat jap done oso aft ur lect wat... Ü got lect at 12 rite...'),
	('UCI-1297', 'uci-sms-v1', 'ham', 'TELL HER I SAID EAT SHIT.'),
	('UCI-1298', 'uci-sms-v1', 'ham', 'Sure! I am driving but will reach my destination soon.'),
	('UCI-1315', 'uci-sms-v1', 'ham', 'How abt making some of the pics bigger?'),
	('UCI-1324', 'uci-sms-v1', 'ham', 'Oh just getting even with u.... u?'),
	('UCI-1334', 'uci-sms-v1', 'ham', 'It''s ok lar. U sleep early too... Nite...'),
	('UCI-1335', 'uci-sms-v1', 'ham', 'Oh... Icic... K lor, den meet other day...'),
	('UCI-1336', 'uci-sms-v1', 'ham', 'Oh ! A half hour is much longer in Syria than Canada, eh ? Wow you must get SO much more work done in a day than us with all that extra time ! *grins*'),
	('UCI-1345', 'uci-sms-v1', 'ham', 'Crazy ar he''s married. Ü like gd looking guys not me. My frens like say he''s korean leona''s fave but i dun thk he is. Aft some thinking mayb most prob i''ll go.'),
	('UCI-1350', 'uci-sms-v1', 'ham', 'Nothing much, chillin at home. Any super bowl plan?'),
	('UCI-1355', 'uci-sms-v1', 'ham', 'Goodnight, sleep well da please take care pa. Please.'),
	('UCI-1359', 'uci-sms-v1', 'ham', 'Good afternoon loverboy ! How goes you day ? Any luck come your way? I think of you, sweetie and send my love across the sea to make you smile and happy'),
	('UCI-1365', 'uci-sms-v1', 'ham', 'Yetunde, i''m sorry but moji and i seem too busy to be able to go shopping. Can you just please find some other way to get what you wanted us to get. Please forgive me. You can reply free via yahoo messenger.'),
	('UCI-1366', 'uci-sms-v1', 'ham', 'Hey i will be really pretty late... You want to go for the lesson first? I will join you. I''m only reaching tp mrt'),
	('UCI-1368', 'uci-sms-v1', 'ham', 'Bbq this sat at mine from 6ish. Ur welcome 2 come'),
	('UCI-1374', 'uci-sms-v1', 'ham', '1) Go to write msg 2) Put on Dictionary mode 3)Cover the screen with hand, 4)Press <#> . 5)Gently remove Ur hand.. Its interesting..:)'),
	('UCI-1376', 'uci-sms-v1', 'spam', '500 New Mobiles from [NUMBER], MUST GO! Txt: NOKIA to No: [CODE] & collect yours today!From ONLY £1 [LINK] 2optout 087187262701.50gbp/mtmsg18 TXTAUCTION'),
	('UCI-1379', 'uci-sms-v1', 'spam', 'Double Mins & Double Txt & 1/2 price Linerental on Latest Orange Bluetooth mobiles. Call MobileUpd8 for the very latest offers. [PHONE] or call2optout/LF56'),
	('UCI-1384', 'uci-sms-v1', 'ham', 'Its ok my arm is feeling weak cuz i got a shot so we can go another time'),
	('UCI-1385', 'uci-sms-v1', 'ham', 'Please reserve ticket on saturday eve from chennai to thirunelvali and again from tirunelvali to chennai on sunday eve...i already see in net..no ticket available..i want to book ticket through tackle ..'),
	('UCI-1388', 'uci-sms-v1', 'ham', 'All e best 4 ur exam later.'),
	('UCI-1393', 'uci-sms-v1', 'ham', 'Haha just kidding, papa needs drugs'),
	('UCI-1399', 'uci-sms-v1', 'ham', 'Then we wait 4 u lor... No need 2 feel bad lar...'),
	('UCI-1403', 'uci-sms-v1', 'ham', 'Kaiez... Enjoy ur tuition... Gee... Thk e second option sounds beta... I''ll go yan jiu den msg u...'),
	('UCI-1407', 'uci-sms-v1', 'ham', 'K..k..any special today?'),
	('UCI-1417', 'uci-sms-v1', 'ham', 'Jay is snickering and tells me that x is totally fucking up the chords as we speak'),
	('UCI-1419', 'uci-sms-v1', 'ham', 'No wonder... Cos i dun rem seeing a silver car... But i thk i saw a black one...'),
	('UCI-1422', 'uci-sms-v1', 'ham', 'No. She''s currently in scotland for that.'),
	('UCI-1426', 'uci-sms-v1', 'ham', 'Yes.. now only saw your message..'),
	('UCI-1429', 'uci-sms-v1', 'ham', 'THING R GOOD THANX GOT EXAMS IN MARCH IVE DONE NO REVISION? IS FRAN STILL WITH BOYF? IVE GOTTA INTERVIW 4 EXETER BIT WORRIED!x'),
	('UCI-1440', 'uci-sms-v1', 'ham', 'Arms fine, how''s Cardiff and uni?'),
	('UCI-1441', 'uci-sms-v1', 'ham', 'In fact when do you leave? I think addie goes back to school tues or wed'),
	('UCI-1443', 'uci-sms-v1', 'ham', 'Ya:)going for restaurant..'),
	('UCI-1447', 'uci-sms-v1', 'ham', 'I am in a marriage function'),
	('UCI-1452', 'uci-sms-v1', 'ham', 'Msg me when rajini comes.'),
	('UCI-1463', 'uci-sms-v1', 'ham', 'Kinda. First one gets in at twelve! Aah. Speak tomo'),
	('UCI-1467', 'uci-sms-v1', 'spam', 'YOU [PHONE] are guaranteed the latests Nokia Phone, a 40GB iPod MP3 player or a £500 prize! Txt word:COLLECT to No:[CODE]! TC-LLC NY-USA 150p/Mt msgrcvd18+'),
	('UCI-1475', 'uci-sms-v1', 'ham', 'Will do, you gonna be at blake''s all night? I might be able to get out of here a little early'),
	('UCI-1481', 'uci-sms-v1', 'ham', 'My trip was ok but quite tiring lor. Uni starts today but it''s ok 4 me cos i''m not taking any modules but jus concentrating on my final yr project.'),
	('UCI-1488', 'uci-sms-v1', 'ham', 'Hello lover! How goes that new job? Are you there now? Are you happy? Do you think of me? I wake, my slave and send you a teasing kiss from across the sea'),
	('UCI-1498', 'uci-sms-v1', 'ham', 'I''m always on yahoo messenger now. Just send the message to me and i.ll get it you may have to send it in the mobile mode sha but i.ll get it. And will reply.'),
	('UCI-1515', 'uci-sms-v1', 'ham', 'Hows the champ just leaving glasgow!'),
	('UCI-1516', 'uci-sms-v1', 'ham', 'K:)all the best:)congrats...'),
	('UCI-1517', 'uci-sms-v1', 'ham', 'I wonder if you''ll get this text?'),
	('UCI-1530', 'uci-sms-v1', 'ham', 'Hey what happen de. Are you alright.'),
	('UCI-1540', 'uci-sms-v1', 'ham', 'Midnight at the earliest'),
	('UCI-1542', 'uci-sms-v1', 'ham', 'K come to nordstrom when you''re done'),
	('UCI-1547', 'uci-sms-v1', 'ham', 'Good afternoon, my love ! Any job prospects ? Are you missing me ? What do you do ? Are you being lazy and bleak, hmmm ? Or happy and filled with my love ?'),
	('UCI-1548', 'uci-sms-v1', 'ham', 'Shant disturb u anymore... Jia you...'),
	('UCI-1556', 'uci-sms-v1', 'ham', 'Yeah we do totes. When u wanna?'),
	('UCI-1565', 'uci-sms-v1', 'ham', 'Get ready to put on your excellent sub face :)'),
	('UCI-1571', 'uci-sms-v1', 'ham', 'I dont have that much image in class.'),
	('UCI-1572', 'uci-sms-v1', 'ham', 'No:-)i got rumour that you going to buy apartment in chennai:-)'),
	('UCI-1588', 'uci-sms-v1', 'ham', 'There are no other charges after transfer charges and you can withdraw anyhow you like'),
	('UCI-1591', 'uci-sms-v1', 'ham', 'I love you. You set my soul on fire. It is not just a spark. But it is a flame. A big rawring flame. XoXo'),
	('UCI-1602', 'uci-sms-v1', 'ham', 'K.then any other special?'),
	('UCI-1606', 'uci-sms-v1', 'ham', 'God picked up a flower and dippeditinaDEW, lovingly touched itwhichturnedinto u, and the he gifted tomeandsaid,THIS FRIEND IS 4U'),
	('UCI-1611', 'uci-sms-v1', 'ham', 'You all ready for * big day tomorrow?'),
	('UCI-1612', 'uci-sms-v1', 'ham', 'I''ll probably be around mu a lot'),
	('UCI-1614', 'uci-sms-v1', 'spam', 'RT-KIng Pro Video Club>> Need help? [EMAIL] or call [PHONE] You must be 16+ Club credits redeemable at [LINK] Enjoy!'),
	('UCI-1623', 'uci-sms-v1', 'ham', 'Living is very simple.. Loving is also simple.. Laughing is too simple.. Winning is tooo simple.. But, being ''SIMPLE'' is very difficult.. Gud nte.:-');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-1625', 'uci-sms-v1', 'ham', 'Ah, well that confuses things, doesn''t it?'),
	('UCI-1627', 'uci-sms-v1', 'ham', 'Hi Dear Call me its urgnt. I don''t know whats your problem. You don''t want to work or if you have any other problem at least tell me. Wating for your reply.'),
	('UCI-1633', 'uci-sms-v1', 'ham', 'We not watching movie already. Xy wants 2 shop so i''m shopping w her now.'),
	('UCI-1635', 'uci-sms-v1', 'ham', 'Yesterday its with me only . Now am going home.'),
	('UCI-1639', 'uci-sms-v1', 'spam', '0A$NETWORKS allow companies to bill for SMS, so they are responsible for their "suppliers", just as a shop has to give a guarantee on what they sell. B. G.'),
	('UCI-1644', 'uci-sms-v1', 'ham', 'Sleeping nt feeling well'),
	('UCI-1651', 'uci-sms-v1', 'ham', 'ITS A LAPTOP TAKE IT WITH YOU.'),
	('UCI-1658', 'uci-sms-v1', 'ham', 'Yes I posted a couple of pics on fb. There''s still snow outside too. I''m just waking up :)'),
	('UCI-1661', 'uci-sms-v1', 'ham', 'Yeah, where''s your class at?'),
	('UCI-1669', 'uci-sms-v1', 'ham', 'So now my dad is gonna call after he gets out of work and ask all these crazy questions.'),
	('UCI-1671', 'uci-sms-v1', 'ham', 'Very hurting n meaningful lines ever: "I compromised everything for my love, But at d end my love compromised me for everything:-(".. Gud mornin:-)'),
	('UCI-1677', 'uci-sms-v1', 'ham', 'Painful words- "I thought being Happy was the most toughest thing on Earth... But, the toughest is acting Happy with all unspoken pain inside.."'),
	('UCI-1679', 'uci-sms-v1', 'ham', 'Lol where do u come up with these ideas?'),
	('UCI-1680', 'uci-sms-v1', 'ham', 'So many people seems to be special at first sight, But only very few will remain special to you till your last sight.. Maintain them till life ends.. Sh!jas'),
	('UCI-1684', 'uci-sms-v1', 'ham', 'HI BABE U R MOST LIKELY TO BE IN BED BUT IM SO SORRY ABOUT TONIGHT! I REALLY WANNA SEE U TOMORROW SO CALL ME AT 9. LOVE ME XXX'),
	('UCI-1689', 'uci-sms-v1', 'spam', 'Free Top ringtone -sub to weekly ringtone-get 1st week free-send SUBPOLY to [CODE]-?3 per week-stop sms-[PHONE]'),
	('UCI-1712', 'uci-sms-v1', 'ham', '(No promises on when though, haven''t even gotten dinner yet)'),
	('UCI-1716', 'uci-sms-v1', 'ham', 'Yeah I don''t see why not'),
	('UCI-1718', 'uci-sms-v1', 'ham', 'Sorry about earlier. Putting out fires.Are you around to talk after 9? Or do you actually have a life, lol!'),
	('UCI-1719', 'uci-sms-v1', 'spam', 'WOW! The Boys R Back. TAKE THAT [NUMBER] UK Tour. Win VIP Tickets & pre-book with VIP Club. Txt CLUB to [CODE]. Trackmarque Ltd info@vipclub4u.'),
	('UCI-1731', 'uci-sms-v1', 'ham', 'Lol yeah at this point I guess not'),
	('UCI-1734', 'uci-sms-v1', 'ham', 'K, can that happen tonight?'),
	('UCI-1741', 'uci-sms-v1', 'ham', 'U guys never invite me anywhere :('),
	('UCI-1742', 'uci-sms-v1', 'spam', 'UR GOING 2 BAHAMAS! CallFREEFONE [PHONE] and speak to a live operator to claim either Bahamas cruise of£2000 CASH 18+only. To opt out txt X to [PHONE]'),
	('UCI-1745', 'uci-sms-v1', 'ham', 'I love to wine and dine my lady!'),
	('UCI-1748', 'uci-sms-v1', 'ham', 'I don know account details..i will ask my mom and send you.my mom is out of reach now.'),
	('UCI-1749', 'uci-sms-v1', 'ham', 'I think u have the wrong number.'),
	('UCI-1750', 'uci-sms-v1', 'ham', 'Feel Yourself That You Are Always Happy.. Slowly It Becomes Your Habit & Finally It Becomes Part Of Your Life.. Follow It.. Happy Morning & Have A Happy Day:)'),
	('UCI-1753', 'uci-sms-v1', 'ham', '* Was thinking about chuckin ur red green n black trainners 2 save carryin them bac on train'),
	('UCI-1754', 'uci-sms-v1', 'ham', 'Give one miss from that number please'),
	('UCI-1755', 'uci-sms-v1', 'ham', 'Jus came back fr lunch wif my sis only. U leh?'),
	('UCI-1761', 'uci-sms-v1', 'ham', 'Do u ever get a song stuck in your head for no reason and it won''t go away til u listen to it like 5 times?'),
	('UCI-1766', 'uci-sms-v1', 'spam', 'Hi [PHONE] IBH Customer Loyalty Offer: The NEW NOKIA[NUMBER] Mobile from ONLY £10 at TXTAUCTION!Txt word:START to No:[CODE] & get Yours Now!4T&'),
	('UCI-1770', 'uci-sms-v1', 'ham', 'How. Its a little difficult but its a simple way to enter this place'),
	('UCI-1783', 'uci-sms-v1', 'ham', ';-( oh well, c u later'),
	('UCI-1788', 'uci-sms-v1', 'ham', 'Do you know why god created gap between your fingers..? So that, One who is made for you comes & fills those gaps by holding your hand with LOVE..!'),
	('UCI-1790', 'uci-sms-v1', 'ham', 'Arun can u transfr me d amt'),
	('UCI-1795', 'uci-sms-v1', 'ham', 'You bad girl. I can still remember them'),
	('UCI-1799', 'uci-sms-v1', 'ham', 'Can i get your opinion on something first?'),
	('UCI-1801', 'uci-sms-v1', 'ham', 'If we hit it off, you can move in with me :)'),
	('UCI-1812', 'uci-sms-v1', 'ham', 'Now, whats your house # again ? And do you have any beer there ?'),
	('UCI-1817', 'uci-sms-v1', 'ham', 'Sian... Aft meeting supervisor got work 2 do liao... U working now?'),
	('UCI-1821', 'uci-sms-v1', 'ham', 'Dunno dat''s wat he told me. Ok lor...'),
	('UCI-1825', 'uci-sms-v1', 'ham', 'Same as u... Dun wan... Y u dun like me already ah... Wat u doing now? Still eating?'),
	('UCI-1841', 'uci-sms-v1', 'ham', 'Are we doing the norm tomorrow? I finish just a 4.15 cos of st tests. Need to sort library stuff out at some point tomo - got letter from today - access til end march so i better get move on!'),
	('UCI-1846', 'uci-sms-v1', 'ham', 'Da is good good player.why he is unsold.'),
	('UCI-1849', 'uci-sms-v1', 'spam', 'FREE NOKIA Or Motorola with upto 12mths 1/2price linerental, 500 FREE x-net mins&100txt/mth FREE B''tooth*. Call Mobileupd8 on [PHONE] or call 2optout/D3WV'),
	('UCI-1852', 'uci-sms-v1', 'ham', 'Then cant get da laptop? My matric card wif ü lei...'),
	('UCI-1865', 'uci-sms-v1', 'ham', 'I''ll let you know when it kicks in'),
	('UCI-1868', 'uci-sms-v1', 'ham', 'Or ü go buy wif him then i meet ü later can?'),
	('UCI-1869', 'uci-sms-v1', 'ham', 'Mmmm ... Fuck ... Not fair ! You know my weaknesses ! *grins* *pushes you to your knee''s* *exposes my belly and pulls your head to it* Don''t forget ... I know yours too *wicked smile*'),
	('UCI-1875', 'uci-sms-v1', 'spam', 'You have WON a guaranteed £1000 cash or a £2000 prize.To claim yr prize call our customer service representative on'),
	('UCI-1886', 'uci-sms-v1', 'ham', 'I love your ass! Do you enjoy doggy style? :)'),
	('UCI-1890', 'uci-sms-v1', 'ham', 'No. On the way home. So if not for the long dry spell the season would have been over'),
	('UCI-1894', 'uci-sms-v1', 'spam', 'CALL [PHONE] & LISTEN TO EXTREME DIRTY LIVE CHAT GOING ON IN THE OFFICE RIGHT NOW TOTAL PRIVACY NO ONE KNOWS YOUR [sic] LISTENING 60P MIN 24/7MP [PHONE]+'),
	('UCI-1898', 'uci-sms-v1', 'ham', 'I tot u outside cos darren say u come shopping. Of course we nice wat. We jus went sim lim look at mp3 player.'),
	('UCI-1901', 'uci-sms-v1', 'ham', 'I love working from home :)'),
	('UCI-1907', 'uci-sms-v1', 'ham', 'There''re some people by mu, I''m at the table by lambda'),
	('UCI-1908', 'uci-sms-v1', 'ham', 'And stop being an old man. You get to build snowman snow angels and snowball fights.'),
	('UCI-1910', 'uci-sms-v1', 'ham', 'Hello beautiful r u ok? I''ve kinda ad a row wiv and he walked out the pub?? I wanted a night wiv u Miss u'),
	('UCI-1912', 'uci-sms-v1', 'ham', 'Becoz its <#> jan whn al the post ofice is in holiday so she cn go fr the post ofice...got it duffer'),
	('UCI-1915', 'uci-sms-v1', 'ham', 'You want to go?'),
	('UCI-1943', 'uci-sms-v1', 'spam', 'WELL DONE! Your 4* Costa Del Sol Holiday or £5000 await collection. Call [PHONE] Now toClaim. SAE, TCs, POBox334, Stockport, SK38xh, Cost£1.50/pm, Max10mins'),
	('UCI-1944', 'uci-sms-v1', 'ham', 'K...k:)why cant you come here and search job:)'),
	('UCI-1954', 'uci-sms-v1', 'ham', 'Nah im goin 2 the wrks with j wot bout u?'),
	('UCI-1961', 'uci-sms-v1', 'ham', 'Howz that persons story'),
	('UCI-1964', 'uci-sms-v1', 'spam', 'it to [CODE]. Your 500 free text messages are valid until 31 December [NUMBER].'),
	('UCI-1973', 'uci-sms-v1', 'ham', 'Enjoy ur life. . Good night'),
	('UCI-1980', 'uci-sms-v1', 'ham', 'No I''m in the same boat. Still here at my moms. Check me out on yo. I''m half naked.'),
	('UCI-1987', 'uci-sms-v1', 'ham', 'The length is e same but e top shorter n i got a fringe now. I thk i''m not going liao. Too lazy. Dun wan 2 distract u also.'),
	('UCI-1992', 'uci-sms-v1', 'ham', 'HI DARLIN IVE JUST GOT BACK AND I HAD A REALLY NICE NIGHT AND THANKS SO MUCH FOR THE LIFT SEE U TOMORROW XXX'),
	('UCI-1994', 'uci-sms-v1', 'spam', 'Free tones Hope you enjoyed your new content. text stop to [CODE] to unsubscribe. help:08712400602450p Provided by [LINK]'),
	('UCI-1996', 'uci-sms-v1', 'ham', 'Have you been practising your curtsey?'),
	('UCI-2001', 'uci-sms-v1', 'ham', 'LMAO where''s your fish memory when I need it?'),
	('UCI-2003', 'uci-sms-v1', 'ham', 'Idea will soon get converted to live:)'),
	('UCI-2014', 'uci-sms-v1', 'ham', 'Beautiful Truth against Gravity.. Read carefully: "Our heart feels light when someone is in it.. But it feels very heavy when someone leaves it.." GOODMORNING'),
	('UCI-2020', 'uci-sms-v1', 'ham', 'Ya it came a while ago'),
	('UCI-2024', 'uci-sms-v1', 'spam', 'U can WIN £100 of Music Gift Vouchers every week starting NOW Txt the word DRAW to [CODE] TsCs [LINK] SkillGame,1Winaweek, age[NUMBER]ppermessSubscription'),
	('UCI-2025', 'uci-sms-v1', 'ham', 'Is there any movie theatre i can go to and watch unlimited movies and just pay once?'),
	('UCI-2033', 'uci-sms-v1', 'ham', 'I noe la... U wana pei bf oso rite... K lor, other days den...'),
	('UCI-2040', 'uci-sms-v1', 'ham', 'Hey are we going for the lo lesson or gym?'),
	('UCI-2047', 'uci-sms-v1', 'ham', 'Okay... I booked all already... Including the one at bugis.'),
	('UCI-2050', 'uci-sms-v1', 'ham', 'So dont use hook up any how'),
	('UCI-2051', 'uci-sms-v1', 'ham', 'How much is blackberry bold2 in nigeria.'),
	('UCI-2052', 'uci-sms-v1', 'ham', 'Hi where you. You in home or calicut?'),
	('UCI-2061', 'uci-sms-v1', 'ham', 'He didn''t see his shadow. We get an early spring yay'),
	('UCI-2063', 'uci-sms-v1', 'ham', 'Hey ! I want you ! I crave you ! I miss you ! I need you ! I love you, Ahmad Saeed al Hallaq ...'),
	('UCI-2064', 'uci-sms-v1', 'ham', 'Is there any training tomorrow?'),
	('UCI-2076', 'uci-sms-v1', 'ham', 'Yar lor actually we quite fast... Cos da ge slow wat... Haha...'),
	('UCI-2097', 'uci-sms-v1', 'ham', 'Probably, want to pick up more?'),
	('UCI-2099', 'uci-sms-v1', 'ham', 'Are you the cutest girl in the world or what'),
	('UCI-2103', 'uci-sms-v1', 'ham', 'I thk 530 lor. But dunno can get tickets a not. Wat u doing now?'),
	('UCI-2111', 'uci-sms-v1', 'ham', 'Lara said she can loan me <#> .'),
	('UCI-2116', 'uci-sms-v1', 'spam', 'Sunshine Hols. To claim ur med holiday send a stamped self address envelope to Drinks on Us UK, PO Box 113, Bray, Wicklow, Eire. Quiz Starts Saturday! Unsub Stop'),
	('UCI-2117', 'uci-sms-v1', 'ham', 'Well I wasn''t available as I washob nobbing with last night so they had to ask Nickey Platt instead of me!;'),
	('UCI-2120', 'uci-sms-v1', 'spam', 'U can WIN £100 of Music Gift Vouchers every week starting NOW Txt the word DRAW to [CODE] TsCs [LINK] SkillGame, 1Winaweek, age16. 150ppermessSubscription'),
	('UCI-2123', 'uci-sms-v1', 'ham', 'In xam hall boy asked girl Tell me the starting term for dis answer I can den manage on my own After lot of hesitation n lookin around silently she said THE! intha ponnungale ipaditan;)'),
	('UCI-2134', 'uci-sms-v1', 'spam', 'Your B4U voucher w/c [NUMBER] is MARSMS. Log onto [LINK] for discount credit. To opt out reply stop. Customer care call [PHONE]'),
	('UCI-2144', 'uci-sms-v1', 'ham', 'You see the requirements please'),
	('UCI-2148', 'uci-sms-v1', 'ham', 'So can collect ur laptop?');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-2157', 'uci-sms-v1', 'ham', 'What year. And how many miles.'),
	('UCI-2165', 'uci-sms-v1', 'ham', 'hi my darlin im on my way to London and we have just been smashed into by another driver! and have a big dent! im really missing u what have u been up to? xxx'),
	('UCI-2166', 'uci-sms-v1', 'ham', 'Nothing really, just making sure everybody''s up to speed'),
	('UCI-2167', 'uci-sms-v1', 'ham', 'I''m not coming home 4 dinner.'),
	('UCI-2173', 'uci-sms-v1', 'ham', 'I wont. So wat''s wit the guys'),
	('UCI-2175', 'uci-sms-v1', 'ham', 'Hiya, had a good day? Have you spoken to since the weekend?'),
	('UCI-2185', 'uci-sms-v1', 'ham', 'Chinatown got porridge, claypot rice, yam cake, fishhead beehoon... Either we eat cheap den go cafe n tok or go nydc or somethin...'),
	('UCI-2194', 'uci-sms-v1', 'ham', 'Congrats ! Treat pending.i am not on mail for 2 days.will mail once thru.Respect mother at home.check mails.'),
	('UCI-2198', 'uci-sms-v1', 'ham', 'Not much, just some textin''. How bout you?'),
	('UCI-2201', 'uci-sms-v1', 'ham', 'Not sure I have the stomach for it ...'),
	('UCI-2203', 'uci-sms-v1', 'ham', 'A boy was late 2 home. His father: "POWER OF FRNDSHIP"'),
	('UCI-2207', 'uci-sms-v1', 'ham', 'Haha, my legs and neck are killing me and my amigos are hoping to end the night with a burn, think I could swing by in like an hour?'),
	('UCI-2210', 'uci-sms-v1', 'spam', 'URGENT!! Your 4* Costa Del Sol Holiday or £5000 await collection. Call [PHONE] Now toClaim. SAE, TC s, POBox334, Stockport, SK38xh, Cost£1.50/pm, Max10mins'),
	('UCI-2211', 'uci-sms-v1', 'ham', 'Hmm well, night night'),
	('UCI-2214', 'uci-sms-v1', 'ham', 'This is one of the days you have a billion classes, right?'),
	('UCI-2215', 'uci-sms-v1', 'ham', 'Goodmorning, today i am late for 2hrs. Because of back pain.'),
	('UCI-2221', 'uci-sms-v1', 'spam', 'You have WON a guaranteed £1000 cash or a £2000 prize. To claim yr prize call our customer service representative on [PHONE] between 10am-7pm Cost 10p'),
	('UCI-2222', 'uci-sms-v1', 'ham', 'But really quite funny lor wat... Then u shd haf run shorter distance wat...'),
	('UCI-2228', 'uci-sms-v1', 'ham', 'If you have belive me. Come to my home.'),
	('UCI-2239', 'uci-sms-v1', 'ham', 'Give her something to drink, if she takes it and doesn''t vomit then you her temp might drop. If she unmits however let me know.'),
	('UCI-2243', 'uci-sms-v1', 'ham', 'U buy newspapers already?'),
	('UCI-2244', 'uci-sms-v1', 'ham', 'Nope wif my sis lor... Aft bathing my dog then i can bathe... Looks like it''s going 2 rain soon.'),
	('UCI-2254', 'uci-sms-v1', 'ham', 'Den wat will e schedule b lk on sun?'),
	('UCI-2265', 'uci-sms-v1', 'spam', 'Not heard from U4 a while. Call 4 rude chat private line [PHONE] to cum. Wan 2C pics of me gettin shagged then text PIX to [NUMBER]. 2End send STOP [NUMBER] SAM xxx'),
	('UCI-2269', 'uci-sms-v1', 'ham', 'Finish liao... U?'),
	('UCI-2274', 'uci-sms-v1', 'ham', 'Haha awesome, I''ve been to 4u a couple times. Who all''s coming?'),
	('UCI-2275', 'uci-sms-v1', 'ham', 'Cold. Dont be sad dear'),
	('UCI-2282', 'uci-sms-v1', 'ham', 'R ü comin back for dinner?'),
	('UCI-2283', 'uci-sms-v1', 'ham', 'I hav almost reached. Call, i m unable to connect u.'),
	('UCI-2286', 'uci-sms-v1', 'ham', 'Velly good, yes please!'),
	('UCI-2287', 'uci-sms-v1', 'ham', 'Hi, wkend ok but journey terrible. Wk not good as have huge back log of marking to do'),
	('UCI-2288', 'uci-sms-v1', 'ham', 'I have had two more letters from . I will copy them for you cos one has a message for you. Speak soon'),
	('UCI-2295', 'uci-sms-v1', 'ham', 'Hello. Damn this christmas thing. I think i have decided to keep this mp3 that doesnt work.'),
	('UCI-2296', 'uci-sms-v1', 'spam', 'You have 1 new message. Please call [PHONE].'),
	('UCI-2306', 'uci-sms-v1', 'ham', 'Friendship poem: Dear O Dear U R Not Near But I Can Hear Dont Get Fear Live With Cheer No More Tear U R Always my Dear. Gud ni8'),
	('UCI-2307', 'uci-sms-v1', 'ham', 'Still in the area of the restaurant. Ill try to come back soon'),
	('UCI-2311', 'uci-sms-v1', 'ham', 'I have 2 sleeping bags, 1 blanket and paper and phone details. Anything else?'),
	('UCI-2319', 'uci-sms-v1', 'ham', 'Waqt se pehle or naseeb se zyada kisi ko kuch nahi milta,Zindgi wo nahi he jo hum sochte hai Zindgi wo hai jo ham jeetey hai..........'),
	('UCI-2322', 'uci-sms-v1', 'ham', 'This pain couldn''t have come at a worse time.'),
	('UCI-2324', 'uci-sms-v1', 'ham', 'Should I be stalking u?'),
	('UCI-2325', 'uci-sms-v1', 'ham', 'Sorry dude. Dont know how i forgot. Even after Dan reminded me. Sorry. Hope you guys had fun.'),
	('UCI-2344', 'uci-sms-v1', 'spam', 'Double your mins & txts on Orange or 1/2 price linerental - Motorola and SonyEricsson with B/Tooth FREE-Nokia FREE Call MobileUpd8 on [PHONE] or2optout/HV9D'),
	('UCI-2351', 'uci-sms-v1', 'ham', 'Yar else i''ll thk of all sorts of funny things.'),
	('UCI-2370', 'uci-sms-v1', 'ham', 'If you r @ home then come down within 5 min'),
	('UCI-2372', 'uci-sms-v1', 'ham', 'That day ü say ü cut ur hair at paragon, is it called hair sense? Do ü noe how much is a hair cut?'),
	('UCI-2374', 'uci-sms-v1', 'ham', 'Watching tv lor... Y she so funny we bluff her 4 wat. Izzit because she thk it''s impossible between us?'),
	('UCI-2391', 'uci-sms-v1', 'ham', 'Boo. How''s things? I''m back at home and a little bored already :-('),
	('UCI-2392', 'uci-sms-v1', 'ham', 'First has she gained more than <#> kg since she took in. Second has she done the blood sugar tests. If she has and its ok and her blood pressure is within normal limits then no worries'),
	('UCI-2396', 'uci-sms-v1', 'ham', 'I don''t run away frm u... I walk slowly & it kills me that u don''t care enough to stop me...'),
	('UCI-2401', 'uci-sms-v1', 'ham', 'Oh... Kay... On sat right?'),
	('UCI-2402', 'uci-sms-v1', 'ham', 'Hi! This is Roger from CL. How are you?'),
	('UCI-2409', 'uci-sms-v1', 'ham', 'Solve d Case : A Man Was Found Murdered On <DECIMAL> . <#> AfterNoon. 1,His wife called Police. 2,Police questioned everyone. 3,Wife: Sir,I was sleeping, when the murder took place. 4.Cook: I was cooking. 5.Gardener: I was picking vegetables. 6.House-Maid: I went 2 d post office. 7.Children: We went 2 play. 8.Neighbour: We went 2 a marriage. Police arrested d murderer Immediately. Who''s It? Reply With Reason, If U r Brilliant.'),
	('UCI-2420', 'uci-sms-v1', 'ham', 'Madam,regret disturbance.might receive a reference check from DLF Premarica.kindly be informed.Rgds,Rakhesh,Kerala.'),
	('UCI-2426', 'uci-sms-v1', 'ham', 'Oh k k:)but he is not a big hitter.anyway good'),
	('UCI-2430', 'uci-sms-v1', 'ham', 'She.s find. I sent you an offline message to know how anjola''s now.'),
	('UCI-2436', 'uci-sms-v1', 'ham', 'Uncle boye. I need movies oh. Guide me. Plus you know torrents are not particularly legal here. And the system is slowing down. What should i do. Have a gr8 day. Plus have you started cos i dont meet you online. How was the honey moon.'),
	('UCI-2442', 'uci-sms-v1', 'ham', 'Great. I''m in church now, will holla when i get out'),
	('UCI-2450', 'uci-sms-v1', 'ham', 'Do u knw dis no. <#> ?'),
	('UCI-2457', 'uci-sms-v1', 'ham', 'Abeg, make profit. But its a start. Are you using it to get sponsors for the next event?'),
	('UCI-2459', 'uci-sms-v1', 'ham', 'K.k..how is your sister kids?'),
	('UCI-2463', 'uci-sms-v1', 'ham', 'Anything lar...'),
	('UCI-2464', 'uci-sms-v1', 'ham', 'Rose needs water, season needs change, poet needs imagination..My phone needs ur sms and i need ur lovely frndship forever....'),
	('UCI-2473', 'uci-sms-v1', 'ham', 'sry can''t talk on phone, with parents'),
	('UCI-2480', 'uci-sms-v1', 'ham', 'Not yet. Just i''d like to keep in touch and it will be the easiest way to do that from barcelona. By the way how ru and how is the house?'),
	('UCI-2485', 'uci-sms-v1', 'ham', 'Mm have some kanji dont eat anything heavy ok'),
	('UCI-2489', 'uci-sms-v1', 'ham', 'K ill drink.pa then what doing. I need srs model pls send it to my mail id pa.'),
	('UCI-2491', 'uci-sms-v1', 'ham', 'I have 2 docs appointments next week.:/ I''m tired of them shoving stuff up me. Ugh why couldn''t I have had a normal body?'),
	('UCI-2493', 'uci-sms-v1', 'ham', 'Greetings me, ! Consider yourself excused.'),
	('UCI-2495', 'uci-sms-v1', 'ham', 'they released another Italian one today and it has a cosign option'),
	('UCI-2502', 'uci-sms-v1', 'ham', 'Remember to ask alex about his pizza'),
	('UCI-2504', 'uci-sms-v1', 'ham', 'Ola would get back to you maybe not today but I ve told him you can be his direct link in the US in getting cars he bids for online, you arrange shipping and you get a cut. Or U????? For a partnership where U????? Invest money for shipping and he takes care of the rest!U??Wud b self reliant soon dnt worry'),
	('UCI-2511', 'uci-sms-v1', 'ham', 'U wake up already? Wat u doing? U picking us up later rite? I''m taking sq825, reaching ard 7 smth 8 like dat. U can check e arrival time. C ya soon...'),
	('UCI-2528', 'uci-sms-v1', 'ham', 'Do u noe how 2 send files between 2 computers?'),
	('UCI-2547', 'uci-sms-v1', 'ham', 'So are you guys asking that i get that slippers again or its gone with last year'),
	('UCI-2549', 'uci-sms-v1', 'spam', 'Text[NUMBER]>> Get more ringtones, logos and games from [LINK] Questions: [EMAIL]'),
	('UCI-2552', 'uci-sms-v1', 'ham', 'Please sen :)my kind advice :-)please come here and try:-)'),
	('UCI-2558', 'uci-sms-v1', 'ham', 'Fuck babe ... What happened to you ? How come you never came back?'),
	('UCI-2563', 'uci-sms-v1', 'ham', 'And maybe some pressies'),
	('UCI-2569', 'uci-sms-v1', 'ham', 'I dont want to hear anything'),
	('UCI-2572', 'uci-sms-v1', 'ham', 'From 5 to 2 only my work timing.'),
	('UCI-2577', 'uci-sms-v1', 'ham', 'Now thats going to ruin your thesis!'),
	('UCI-2585', 'uci-sms-v1', 'ham', 'Goodmorning, today i am late for 1hr.'),
	('UCI-2587', 'uci-sms-v1', 'ham', 'I will be outside office take all from there'),
	('UCI-2593', 'uci-sms-v1', 'ham', 'Still work going on:)it is very small house.'),
	('UCI-2596', 'uci-sms-v1', 'ham', 'That''s the thing with apes, u can fight to the death to keep something, but the minute they have it when u let go, thats it!'),
	('UCI-2599', 'uci-sms-v1', 'ham', 'Got fujitsu, ibm, hp, toshiba... Got a lot of model how to say...'),
	('UCI-2605', 'uci-sms-v1', 'ham', '"Im at arestaurant eating squid! i will be out about [NUMBER] wanna dosomething or is that to late?"'),
	('UCI-2606', 'uci-sms-v1', 'ham', 'You call times job today ok umma and ask them to speed up'),
	('UCI-2608', 'uci-sms-v1', 'ham', 'R U &SAM P IN EACHOTHER. IF WE MEET WE CAN GO 2 MY HOUSE'),
	('UCI-2613', 'uci-sms-v1', 'spam', 'Knock Knock Txt whose there to [CODE] to enter r weekly draw 4 a £250 gift voucher 4 a store of yr choice. T&Cs [LINK] age16 to stoptxtstop£1.50/week'),
	('UCI-2625', 'uci-sms-v1', 'ham', 'I''m coming home 4 dinner.'),
	('UCI-2659', 'uci-sms-v1', 'ham', 'Dai <#> naal eruku.'),
	('UCI-2662', 'uci-sms-v1', 'ham', 'Want to finally have lunch today?'),
	('UCI-2663', 'uci-sms-v1', 'ham', 'Do you know when dad will be back?'),
	('UCI-2666', 'uci-sms-v1', 'ham', 'He remains a bro amongst bros'),
	('UCI-2676', 'uci-sms-v1', 'ham', 'I am 6 ft. We will be a good combination!'),
	('UCI-2677', 'uci-sms-v1', 'ham', 'I''m sick !! I''m needy !! I want you !! *pouts* *stomps feet* Where are you ?! *pouts* *stomps feet* I want my slave !! I want him now !!'),
	('UCI-2685', 'uci-sms-v1', 'ham', 'I''m okay. Chasing the dream. What''s good. What are you doing next.'),
	('UCI-2690', 'uci-sms-v1', 'ham', 'Yes I know the cheesy songs from frosty the snowman :)'),
	('UCI-2692', 'uci-sms-v1', 'spam', 'sports fans - get the latest sports news str* 2 ur mobile 1 wk FREE PLUS a FREE TONE Txt SPORT ON to [NUMBER] [LINK] [PHONE]+ norm 4txt/120p');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-2693', 'uci-sms-v1', 'ham', 'Hey tmr meet at bugis 930 ?'),
	('UCI-2705', 'uci-sms-v1', 'ham', 'Yup no more already... Thanx 4 printing n handing it up.'),
	('UCI-2711', 'uci-sms-v1', 'ham', 'Sorry de i went to shop.'),
	('UCI-2712', 'uci-sms-v1', 'spam', 'Hope you enjoyed your new content. text stop to [CODE] to unsubscribe. help:08712400602450p Provided by [LINK]'),
	('UCI-2717', 'uci-sms-v1', 'ham', 'Cool. I am <#> inches long. hope you like them big!'),
	('UCI-2732', 'uci-sms-v1', 'ham', 'I havent lei.. Next mon can?'),
	('UCI-2736', 'uci-sms-v1', 'ham', 'Can you do a mag meeting this avo at some point?'),
	('UCI-2737', 'uci-sms-v1', 'ham', 'I meant middle left or right?'),
	('UCI-2742', 'uci-sms-v1', 'ham', 'Nothing. Can...'),
	('UCI-2747', 'uci-sms-v1', 'ham', 'R ü going 4 today''s meeting?'),
	('UCI-2749', 'uci-sms-v1', 'ham', 'Ya had just now.onion roast.'),
	('UCI-2769', 'uci-sms-v1', 'ham', 'Wow v v impressed. Have funs shopping!'),
	('UCI-2781', 'uci-sms-v1', 'ham', 'Well I might not come then...'),
	('UCI-2782', 'uci-sms-v1', 'ham', 'Long after I quit. I get on only like 5 minutes a day as it is.'),
	('UCI-2787', 'uci-sms-v1', 'ham', 'Yeah get the unlimited'),
	('UCI-2788', 'uci-sms-v1', 'ham', 'cThen i thk shd b enuff.. Still got conclusion n contents pg n references.. I''ll b doing da contents pg n cover pg..'),
	('UCI-2792', 'uci-sms-v1', 'spam', 'U''ve Bin Awarded £50 to Play 4 Instant Cash. Call [PHONE] To Claim. EVERY 9th Player Wins Min £50-£500. OptOut [PHONE]'),
	('UCI-2797', 'uci-sms-v1', 'ham', 'How will I creep on you now? ;_;'),
	('UCI-2812', 'uci-sms-v1', 'ham', 'Mm so you asked me not to call radio'),
	('UCI-2816', 'uci-sms-v1', 'ham', 'Alright if you''re sure, let me know when you''re leaving'),
	('UCI-2818', 'uci-sms-v1', 'ham', 'Genius what''s up. How your brother. Pls send his number to my skype.'),
	('UCI-2819', 'uci-sms-v1', 'spam', 'Gr8 Poly tones 4 ALL mobs direct 2u rply with POLY TITLE to [NUMBER] eg POLY BREATHE1 Titles: CRAZYIN, SLEEPINGWITH, FINEST, YMCA :[LINK] POBox365O4W45WQ 300p'),
	('UCI-2835', 'uci-sms-v1', 'spam', 'You''ve won tkts to the EURO[NUMBER] CUP FINAL or £800 CASH, to collect CALL [PHONE] b[NUMBER], POBOX 7876150ppm'),
	('UCI-2860', 'uci-sms-v1', 'ham', 'In life when you face choices Just toss a coin not becoz its settle the question But while the coin in the air U will know what your heart is hoping for. Gudni8'),
	('UCI-2862', 'uci-sms-v1', 'ham', 'I want to be there so i can kiss you and feel you next to me'),
	('UCI-2863', 'uci-sms-v1', 'ham', 'I am not at all happy with what you saying or doing'),
	('UCI-2865', 'uci-sms-v1', 'ham', 'Ok that would b lovely, if u r sure. Think about wot u want to do, drinkin, dancin, eatin, cinema, in, out, about... Up to u! Wot about ?'),
	('UCI-2866', 'uci-sms-v1', 'ham', 'What I''m saying is if you haven''t explicitly told nora I know someone I''m probably just not gonna bother'),
	('UCI-2876', 'uci-sms-v1', 'ham', 'Crucify is c not s. You should have told me earlier.'),
	('UCI-2879', 'uci-sms-v1', 'ham', 'twenty past five he said will this train have been to durham already or not coz i am in a reserved seat'),
	('UCI-2885', 'uci-sms-v1', 'ham', 'Anything lor is she coming?'),
	('UCI-2886', 'uci-sms-v1', 'ham', 'Cbe is really good nowadays:)lot of shop and showrooms:)city is shaping good.'),
	('UCI-2893', 'uci-sms-v1', 'ham', 'Yeah there''s quite a bit left, I''ll swing by tomorrow when I get up'),
	('UCI-2897', 'uci-sms-v1', 'ham', 'Went to ganesh dress shop'),
	('UCI-2898', 'uci-sms-v1', 'spam', 'pdate_Now - Double mins and [NUMBER] txts on Orange tariffs. Latest Motorola, SonyEricsson & Nokia & Bluetooth FREE! Call MobileUpd8 on [PHONE] or call2optout/!YHL'),
	('UCI-2920', 'uci-sms-v1', 'ham', 'Thanks chikku..:-) gud nyt:-*'),
	('UCI-2922', 'uci-sms-v1', 'ham', 'Thanx 4 the time we''ve spent 2geva, its bin mint! Ur my Baby and all I want is u!xxxx'),
	('UCI-2930', 'uci-sms-v1', 'ham', 'Anything...'),
	('UCI-2943', 'uci-sms-v1', 'ham', 'My supervisor find 4 me one lor i thk his students. I havent ask her yet. Tell u aft i ask her.'),
	('UCI-2949', 'uci-sms-v1', 'ham', 'Leave it. U will always be ignorant.'),
	('UCI-2963', 'uci-sms-v1', 'ham', 'I''m doing da intro covers energy trends n pros n cons... Brief description of nuclear fusion n oso brief history of iter n jet got abt 7 n half pages..'),
	('UCI-2964', 'uci-sms-v1', 'ham', '"NONE!NOWHERE IKNO DOESDISCOUNT!SHITINNIT"'),
	('UCI-2971', 'uci-sms-v1', 'ham', 'Ma head dey swell oh. Thanks for making my day'),
	('UCI-2972', 'uci-sms-v1', 'ham', 'U should make a fb list'),
	('UCI-2978', 'uci-sms-v1', 'ham', 'I love u 2 my little pocy bell I am sorry but I love u'),
	('UCI-2979', 'uci-sms-v1', 'ham', 'Ok omw now, you at castor?'),
	('UCI-2981', 'uci-sms-v1', 'spam', 'Xmas Offer! Latest Motorola, SonyEricsson & Nokia & FREE Bluetooth or DVD! Double Mins & [NUMBER] Txt on Orange. Call MobileUpd8 on [PHONE] or call2optout/4QF2'),
	('UCI-2982', 'uci-sms-v1', 'ham', 'What u mean u almost done? Done wif sleeping? But i tot u going to take a nap.. Yup i send her liao so i''m picking her up at ard 4 smth lor..'),
	('UCI-2985', 'uci-sms-v1', 'ham', 'What should i eat fo lunch senor'),
	('UCI-2999', 'uci-sms-v1', 'ham', 'Don know..he is watching film in computer..'),
	('UCI-3002', 'uci-sms-v1', 'ham', 'Id onluy matters when getting on from offcampus'),
	('UCI-3004', 'uci-sms-v1', 'ham', 'Excellent, I''ll see what riley''s plans are'),
	('UCI-3015', 'uci-sms-v1', 'spam', 'FREE UNLIMITED HARDCORE PORN direct 2 your mobile Txt PORN to [CODE] & get FREE access for 24 hrs then chrgd@50p per day txt Stop 2exit. This msg is free'),
	('UCI-3017', 'uci-sms-v1', 'ham', '<#> mins but i had to stop somewhere first.'),
	('UCI-3028', 'uci-sms-v1', 'ham', 'I finished my lunch already. U wake up already?'),
	('UCI-3040', 'uci-sms-v1', 'ham', 'You are not bothering me but you have to trust my answers. Pls.'),
	('UCI-3042', 'uci-sms-v1', 'ham', 'One day a crab was running on the sea shore..The waves came n cleared the footprints of the crab.. Crab asked: being my frnd y r u clearing my beautiful footprints? Waves replied: A fox was following ur footprints to catch you! thats y i cleared it off:) frndsship never lets u dwn :-) GUD nyt..'),
	('UCI-3046', 'uci-sms-v1', 'ham', 'Let me know how it changes in the next 6hrs. It can even be appendix but you are out of that age range. However its not impossible. So just chill and let me know in 6hrs'),
	('UCI-3047', 'uci-sms-v1', 'ham', 'Hello, yeah i''ve just got out of the bath and need to do my hair so i''ll come up when i''m done, yeah?'),
	('UCI-3049', 'uci-sms-v1', 'ham', 'Ok. Not much to do here though. H&M Friday, cant wait. Dunno wot the hell im gonna do for another 3 weeks! Become a slob- oh wait, already done that!'),
	('UCI-3053', 'uci-sms-v1', 'ham', 'Awesome question with a cute answer: Someone asked a boy "how is ur life?" . . He smiled & answered: . . "She is fine!" Gudnite'),
	('UCI-3054', 'uci-sms-v1', 'ham', 'Please leave this topic..sorry for telling that..'),
	('UCI-3056', 'uci-sms-v1', 'ham', 'What happened to our yo date?'),
	('UCI-3058', 'uci-sms-v1', 'ham', 'Webpage s not available!'),
	('UCI-3065', 'uci-sms-v1', 'spam', 'Hi babe its Jordan, how r u? Im home from abroad and lonely, text me back if u wanna chat xxSP [LINK] Text stop to stopCost 150p [PHONE]'),
	('UCI-3076', 'uci-sms-v1', 'ham', 'Don know. I did''t msg him recently.'),
	('UCI-3077', 'uci-sms-v1', 'ham', 'Take us out shopping and Mark will distract Isaiah.=D'),
	('UCI-3083', 'uci-sms-v1', 'ham', 'Have a great trip to India. And bring the light to everyone not just with the project but with everyone that is lucky to see you smile. Bye. Abiola'),
	('UCI-3088', 'uci-sms-v1', 'ham', 'I wish that I was with you. Holding you tightly. Making you see how important you are. How much you mean to me ... How much I need you ... In my life ...'),
	('UCI-3090', 'uci-sms-v1', 'ham', '''Wnevr i wana fal in luv vth my books, My bed fals in luv vth me..!'''' . Yen madodu, nav pretsorginta, nammanna pretsovru important alwa....!!:) Gud eveB-).'),
	('UCI-3097', 'uci-sms-v1', 'ham', 'Olol i printed out a forum post by a guy with the exact same prob which was fixed with a gpu replacement. Hopefully they dont ignore that.'),
	('UCI-3104', 'uci-sms-v1', 'ham', 'Even if he my friend he is a priest call him now'),
	('UCI-3111', 'uci-sms-v1', 'ham', 'Lol I was gonna last month. I cashed some in but I left <#> just in case. I was collecting more during the week cause they announced it on the blog.'),
	('UCI-3121', 'uci-sms-v1', 'ham', 'Stop knowing me so well!'),
	('UCI-3122', 'uci-sms-v1', 'ham', 'Good evening! this is roger. How are you?'),
	('UCI-3127', 'uci-sms-v1', 'spam', '1st wk FREE! Gr8 tones str8 2 u each wk. Txt NOKIA ON to [NUMBER] for Classic Nokia tones or HIT ON to [NUMBER] for Polys. Nokia/150p Poly/200p 16+'),
	('UCI-3128', 'uci-sms-v1', 'ham', 'U coming 2 pick me?'),
	('UCI-3129', 'uci-sms-v1', 'ham', 'Thats cool. i liked your photos. You are very sexy!'),
	('UCI-3130', 'uci-sms-v1', 'ham', 'would u fuckin believe it they didnt know i had thurs pre booked off so they re cancelled me AGAIN! that needs to b sacked'),
	('UCI-3131', 'uci-sms-v1', 'ham', 'Haha better late than ever, any way I could swing by?'),
	('UCI-3139', 'uci-sms-v1', 'ham', 'You''re right I have now that I think about it'),
	('UCI-3141', 'uci-sms-v1', 'ham', 'Is ur lecture over?'),
	('UCI-3147', 'uci-sms-v1', 'ham', 'I.ll get there tomorrow and send it to you'),
	('UCI-3150', 'uci-sms-v1', 'ham', '"CHEERS U TEX MECAUSE U WEREBORED! YEAH OKDEN HUNNY R UIN WK SAT?SOUND''S LIKEYOUR HAVIN GR8FUN J! KEEP UPDAT COUNTINLOTS OF LOVEME XXXXX."'),
	('UCI-3153', 'uci-sms-v1', 'ham', 'Yeah but which is worse for i'),
	('UCI-3155', 'uci-sms-v1', 'ham', 'I tagged MY friends that you seemed to count as YOUR friends.'),
	('UCI-3167', 'uci-sms-v1', 'ham', 'Cheers for the card ... Is it that time of year already?'),
	('UCI-3180', 'uci-sms-v1', 'ham', 'K k :-):-) then watch some films.'),
	('UCI-3183', 'uci-sms-v1', 'ham', 'So many people seems to be special at first sight, But only very few will remain special to you till your last sight.. Maintain them till life ends.. take cr da'),
	('UCI-3187', 'uci-sms-v1', 'ham', 'MAYBE IF YOU WOKE UP BEFORE FUCKING 3 THIS WOULDN''T BE A PROBLEM.'),
	('UCI-3194', 'uci-sms-v1', 'ham', 'Is ur paper today in e morn or aft?'),
	('UCI-3196', 'uci-sms-v1', 'ham', 'And you! Will expect you whenever you text! Hope all goes well tomo'),
	('UCI-3202', 'uci-sms-v1', 'ham', 'Just curious because my cuz asked what I was up to'),
	('UCI-3208', 'uci-sms-v1', 'ham', 'At home also.'),
	('UCI-3210', 'uci-sms-v1', 'ham', 'Oops my phone died and I didn''t even know. Yeah I like it better.'),
	('UCI-3216', 'uci-sms-v1', 'ham', 'Babe, have you got enough money to pick up bread and milk ? And I''ll give you it back when you get home ?'),
	('UCI-3217', 'uci-sms-v1', 'ham', 'I want snow. It''s just freezing and windy.'),
	('UCI-3221', 'uci-sms-v1', 'ham', 'Me too baby! I promise to treat you well! I bet you will take good care of me...'),
	('UCI-3227', 'uci-sms-v1', 'ham', 'I need... Coz i never go before'),
	('UCI-3233', 'uci-sms-v1', 'ham', 'No plm i will come da. On the way.');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-3240', 'uci-sms-v1', 'ham', 'Good. No swimsuit allowed :)'),
	('UCI-3245', 'uci-sms-v1', 'ham', 'Pls accept me for one day. Or am begging you change the number.'),
	('UCI-3246', 'uci-sms-v1', 'ham', 'Squeeeeeze!! This is christmas hug.. If u lik my frndshp den hug me back.. If u get 3 u r cute:) 6 u r luvd:* 9 u r so lucky;) None? People hate u:'),
	('UCI-3249', 'uci-sms-v1', 'ham', '* You gonna ring this weekend or wot?'),
	('UCI-3252', 'uci-sms-v1', 'ham', 'Babe, I need your advice'),
	('UCI-3257', 'uci-sms-v1', 'ham', 'HI ITS KATE CAN U GIVE ME A RING ASAP XXX'),
	('UCI-3264', 'uci-sms-v1', 'ham', 'O shore are you takin the bus'),
	('UCI-3269', 'uci-sms-v1', 'ham', 'Ok then i come n pick u at engin?'),
	('UCI-3283', 'uci-sms-v1', 'ham', 'I tot it''s my group mate... Lucky i havent reply... Wat time do ü need to leave...'),
	('UCI-3298', 'uci-sms-v1', 'ham', 'Hi there. We have now moved in2 our pub . Would be great 2 c u if u cud come up.'),
	('UCI-3302', 'uci-sms-v1', 'ham', 'Just do what ever is easier for you'),
	('UCI-3310', 'uci-sms-v1', 'ham', 'But i''m surprised she still can guess right lor...'),
	('UCI-3315', 'uci-sms-v1', 'ham', 'Huh... Hyde park not in mel ah, opps, got confused... Anyway, if tt''s e best choice den we juz have to take it...'),
	('UCI-3316', 'uci-sms-v1', 'ham', 'Oh gei. That happend to me in tron. Maybe ill dl it in 3d when its out'),
	('UCI-3318', 'uci-sms-v1', 'ham', 'I know girls always safe and selfish know i got it pa. Thank you. good night.'),
	('UCI-3341', 'uci-sms-v1', 'ham', 'Babe !!!! I LOVE YOU !!!! *covers your face in kisses*'),
	('UCI-3346', 'uci-sms-v1', 'ham', 'Oh great. I.ll disturb him more so that we can talk.'),
	('UCI-3347', 'uci-sms-v1', 'ham', 'Reverse is cheating. That is not mathematics.'),
	('UCI-3355', 'uci-sms-v1', 'ham', 'I emailed yifeng my part oredi.. Can ü get it fr him..'),
	('UCI-3357', 'uci-sms-v1', 'ham', 'Minimum walk is 3miles a day.'),
	('UCI-3364', 'uci-sms-v1', 'ham', 'No messages on her phone. I''m holding it now'),
	('UCI-3370', 'uci-sms-v1', 'ham', 'Hey elaine, is today''s meeting still on?'),
	('UCI-3374', 'uci-sms-v1', 'ham', 'And now electricity just went out fml.'),
	('UCI-3375', 'uci-sms-v1', 'ham', 'Looks like you found something to do other than smoke, great job!'),
	('UCI-3376', 'uci-sms-v1', 'ham', 'Also andros ice etc etc'),
	('UCI-3388', 'uci-sms-v1', 'ham', 'Oops - am at my mum''s in somerset... Bit far! Back tomo, see you soon x'),
	('UCI-3394', 'uci-sms-v1', 'ham', 'What r u cooking me for dinner?'),
	('UCI-3401', 'uci-sms-v1', 'ham', 'Yeah we wouldn''t leave for an hour at least, how''s 4 sound?'),
	('UCI-3406', 'uci-sms-v1', 'ham', 'Then ü ask dad to pick ü up lar... Ü wan 2 stay until 6 meh...'),
	('UCI-3411', 'uci-sms-v1', 'ham', 'Whats that coming over the hill..... Is it a monster! Hope you have a great day. Things r going fine here, busy though!'),
	('UCI-3443', 'uci-sms-v1', 'spam', 'Get a FREE mobile video player FREE movie. To collect text GO to [CODE]. Its free! Extra films can be ordered t''s and c''s apply. 18 yrs only'),
	('UCI-3448', 'uci-sms-v1', 'ham', 'Mon okie lor... Haha, best is cheap n gd food la, ex oso okie... Depends on whether wana eat western or chinese food... Den which u prefer...'),
	('UCI-3450', 'uci-sms-v1', 'ham', 'Its <#> k here oh. Should i send home for sale.'),
	('UCI-3466', 'uci-sms-v1', 'ham', 'My phone'),
	('UCI-3467', 'uci-sms-v1', 'ham', 'Haha figures, well I found the piece and priscilla''s bowl'),
	('UCI-3476', 'uci-sms-v1', 'ham', ', how''s things? Just a quick question.'),
	('UCI-3482', 'uci-sms-v1', 'ham', 'What was she looking for?'),
	('UCI-3486', 'uci-sms-v1', 'ham', 'Tell my bad character which u Dnt lik in me. I''ll try to change in <#> . I ll add tat 2 my new year resolution. Waiting for ur reply.Be frank...good morning.'),
	('UCI-3489', 'uci-sms-v1', 'ham', 'Change windows logoff sound..'),
	('UCI-3498', 'uci-sms-v1', 'ham', 'Happy birthday... May u find ur prince charming soon n dun work too hard...'),
	('UCI-3502', 'uci-sms-v1', 'spam', '[EMAIL] (Bank of Granite issues Strong-Buy) EXPLOSIVE PICK FOR OUR MEMBERS *****UP OVER 300% *********** Nasdaq Symbol CDGT That is a $5.00 per..'),
	('UCI-3503', 'uci-sms-v1', 'ham', 'says the <#> year old with a man and money. I''m down to my last <#> . Still waiting for that check.'),
	('UCI-3511', 'uci-sms-v1', 'ham', 'Hi Petey!noi''m ok just wanted 2 chat coz avent spoken 2 u 4 a long time-hope ur doin alrite.have good nit at js love ya am.x'),
	('UCI-3513', 'uci-sms-v1', 'ham', 'I''m serious. You are in the money base'),
	('UCI-3514', 'uci-sms-v1', 'ham', 'Already one guy loving you:-.'),
	('UCI-3515', 'uci-sms-v1', 'ham', 'Staff of placement training in Amrita college.'),
	('UCI-3516', 'uci-sms-v1', 'ham', 'I always chat with you. In fact i need money can you raise me?'),
	('UCI-3518', 'uci-sms-v1', 'ham', 'Well, I was about to give up cos they all said no they didn''t do one nighters. I persevered and found one but it is very cheap so i apologise in advance. It is just somewhere to sleep isnt it?'),
	('UCI-3520', 'uci-sms-v1', 'ham', 'Are you willing to go for apps class.'),
	('UCI-3523', 'uci-sms-v1', 'ham', 'Hey... are you going to quit soon? Xuhui and i working till end of the month'),
	('UCI-3525', 'uci-sms-v1', 'ham', 'Try neva mate!!'),
	('UCI-3530', 'uci-sms-v1', 'spam', 'You are a £1000 winner or Guaranteed Caller Prize, this is our Final attempt to contact you! To Claim Call [PHONE] Now! 150ppmPOBox[NUMBER]BhamB64XE'),
	('UCI-3532', 'uci-sms-v1', 'ham', 'Tyler (getting an 8th) has to leave not long after 9, can you get here in like an hour?'),
	('UCI-3534', 'uci-sms-v1', 'ham', 'Actually, my mobile is full of msg. And i m doing a work online, where i need to send them <#> sent msg i wil explain u later.'),
	('UCI-3536', 'uci-sms-v1', 'ham', 'Good evening! How are you?'),
	('UCI-3547', 'uci-sms-v1', 'ham', 'Thank You meet you monday'),
	('UCI-3557', 'uci-sms-v1', 'spam', 'From next month get upto 50% More Calls 4 Ur standard network charge 2 activate Call [PHONE] C [LINK] 1st4Terms PoBox84 M26 3UZ Cost £1.50 min MobcudB more'),
	('UCI-3563', 'uci-sms-v1', 'spam', 'Text BANNEDUK to [CODE] to see! cost 150p textoperator g696ga 18+ XXX'),
	('UCI-3565', 'uci-sms-v1', 'spam', 'Auction round 4. The highest bid is now £54. Next maximum bid is £71. To bid, send BIDS e. g. 10 (to bid £10) to [CODE]. Good luck.'),
	('UCI-3570', 'uci-sms-v1', 'ham', 'Sent me de webadres for geting salary slip'),
	('UCI-3571', 'uci-sms-v1', 'ham', 'She''s fine. Sends her greetings'),
	('UCI-3572', 'uci-sms-v1', 'spam', 'Customer Loyalty Offer:The NEW Nokia[NUMBER] Mobile from ONLY £10 at TXTAUCTION! Txt word: START to No: [CODE] & get yours Now! 4T&Ctxt TC 150p/MTmsg'),
	('UCI-3591', 'uci-sms-v1', 'ham', 'I''ve sent my wife your text. After we buy them she''ll tell you what to do. So just relax. We should go get them this wkend.'),
	('UCI-3592', 'uci-sms-v1', 'ham', 'I am in escape theatre now. . Going to watch KAVALAN in a few minutes'),
	('UCI-3594', 'uci-sms-v1', 'ham', 'I anything lor...'),
	('UCI-3602', 'uci-sms-v1', 'ham', 'I know you mood off today'),
	('UCI-3610', 'uci-sms-v1', 'ham', 'Pls come quick cant bare this.'),
	('UCI-3616', 'uci-sms-v1', 'ham', 'Ok c ü then.'),
	('UCI-3618', 'uci-sms-v1', 'ham', 'Can you please ask macho what his price range is, does he want something new or used plus it he only interfued in the blackberry bold <#> or any bb'),
	('UCI-3627', 'uci-sms-v1', 'ham', 'I want to tel u one thing u should not mistake me k THIS IS THE MESSAGE THAT YOU SENT:)'),
	('UCI-3643', 'uci-sms-v1', 'spam', 'You can stop further club tones by replying "STOP MIX" See [LINK] html for terms. Club tones cost GBP4.50/week. MFL, PO Box [NUMBER] MK45 2WT (2/3)'),
	('UCI-3648', 'uci-sms-v1', 'ham', 'Carlos says we can pick up from him later so yeah we''re set'),
	('UCI-3651', 'uci-sms-v1', 'ham', 'Hmm ill have to think about it... ok you''re forgiven! =D'),
	('UCI-3653', 'uci-sms-v1', 'ham', 'Want to send me a virtual hug?... I need one'),
	('UCI-3657', 'uci-sms-v1', 'ham', 'Senthil group company Apnt 5pm.'),
	('UCI-3658', 'uci-sms-v1', 'ham', 'Oh really?? Did you make it on air? What''s your talent?'),
	('UCI-3664', 'uci-sms-v1', 'ham', 'What are you doing in langport? Sorry, but I''ll probably be in bed by 9pm. It sucks being ill at xmas! When do you and go2sri lanka?'),
	('UCI-3678', 'uci-sms-v1', 'ham', 'Hey r ü still online? I''ve finished the formatting...'),
	('UCI-3680', 'uci-sms-v1', 'spam', 'Promotion Number: [NUMBER] - UR awarded a City Break and could WIN a £200 Summer Shopping spree every WK. Txt STORE to [CODE] . SkilGme. TsCs[NUMBER]Winawk!Age16 £1.50perWKsub'),
	('UCI-3689', 'uci-sms-v1', 'ham', 'Great! I shoot big loads so get ready!'),
	('UCI-3695', 'uci-sms-v1', 'ham', 'I was about to do it when i texted. I finished a long time ago and showered and er''ything!'),
	('UCI-3698', 'uci-sms-v1', 'ham', 'I am in tirupur. call you da.'),
	('UCI-3704', 'uci-sms-v1', 'ham', 'Hey loverboy! I love you !! I had to tell ... I look at your picture and ache to feel you between my legs ... Fuck I want you ... I need you ... I crave you .'),
	('UCI-3724', 'uci-sms-v1', 'ham', 'I''m in a movie... Collect car oredi...'),
	('UCI-3727', 'uci-sms-v1', 'ham', 'Nothing spl..wat abt u and whr ru?'),
	('UCI-3729', 'uci-sms-v1', 'ham', 'Aldrine, rakhesh ex RTM here.pls call.urgent.'),
	('UCI-3732', 'uci-sms-v1', 'ham', 'I guess you could be as good an excuse as any, lol.'),
	('UCI-3735', 'uci-sms-v1', 'ham', 'Old Orchard near univ. How about you?'),
	('UCI-3738', 'uci-sms-v1', 'ham', 'Hows the street where the end of library walk is?'),
	('UCI-3744', 'uci-sms-v1', 'ham', 'Hey i''m bored... So i''m thinking of u... So wat r u doing?'),
	('UCI-3745', 'uci-sms-v1', 'ham', 'Nah, Wednesday. When should I bring the mini cheetos bag over?'),
	('UCI-3746', 'uci-sms-v1', 'ham', 'Nobody names their penis a girls name this story doesn''t add up at all'),
	('UCI-3754', 'uci-sms-v1', 'ham', 'Why are u up so early?'),
	('UCI-3768', 'uci-sms-v1', 'ham', 'Yes.mum lookin strong:)'),
	('UCI-3781', 'uci-sms-v1', 'spam', 'Claim a 200 shopping spree, just call [PHONE] now! Have you won! MobStoreQuiz10ppm'),
	('UCI-3787', 'uci-sms-v1', 'ham', 'Let me know if you need anything else. Salad or desert or something... How many beers shall i get?'),
	('UCI-3805', 'uci-sms-v1', 'ham', 'Yup song bro. No creative. Neva test quality. He said check review online.'),
	('UCI-3806', 'uci-sms-v1', 'ham', 'No dude, its not fake..my frnds got money, thts y i''m reffering u..if u member wit my mail link, u vl be credited <#> rs and il be getiing <#> rs..i can draw my acc wen it is <#> rs..'),
	('UCI-3812', 'uci-sms-v1', 'ham', 'Aight, can you text me the address?'),
	('UCI-3816', 'uci-sms-v1', 'ham', 'Can. Dunno wat to get 4 her...');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-3817', 'uci-sms-v1', 'ham', 'Not yet chikku..k, then wat abt tht guy did he stopped irritating or msging to u..'),
	('UCI-3818', 'uci-sms-v1', 'ham', 'How long does it take to get it.'),
	('UCI-3822', 'uci-sms-v1', 'ham', 'I got arrested for possession at, I shit you not, <TIME> pm'),
	('UCI-3824', 'uci-sms-v1', 'ham', 'Just normal only here :)'),
	('UCI-3828', 'uci-sms-v1', 'ham', 'Goodmorning,my grandfather expired..so am on leave today.'),
	('UCI-3838', 'uci-sms-v1', 'ham', 'Then ü come n pick me at 530 ar?'),
	('UCI-3839', 'uci-sms-v1', 'ham', 'Early bird! Any purchases yet?'),
	('UCI-3842', 'uci-sms-v1', 'ham', 'HEY MATE! HOWS U HONEY?DID U AVE GOOD HOLIDAY? GIMMI DE GOSS!x'),
	('UCI-3843', 'uci-sms-v1', 'ham', 'Howz pain.it will come down today.do as i said ystrday.ice and medicine.'),
	('UCI-3845', 'uci-sms-v1', 'ham', 'Yes ammae....life takes lot of turns you can only sit and try to hold the steering...'),
	('UCI-3848', 'uci-sms-v1', 'ham', 'Pls go there today <#> . I dont want any excuses'),
	('UCI-3853', 'uci-sms-v1', 'ham', 'We have all rounder:)so not required:)'),
	('UCI-3854', 'uci-sms-v1', 'ham', 'No, its true..k,Do u knw dis no. <#> ?'),
	('UCI-3859', 'uci-sms-v1', 'ham', 'No! But we found a diff farm shop to buy some cheese. On way back now, can i call in?'),
	('UCI-3866', 'uci-sms-v1', 'ham', 'A pure hearted person can have a wonderful smile that makes even his/her enemies to feel guilty for being an enemy.. So catch the world with your smile..:) GOODMORNING & HAVE A SMILEY SUNDAY..:)'),
	('UCI-3870', 'uci-sms-v1', 'ham', 'not that I know of, most people up here are still out of town'),
	('UCI-3871', 'uci-sms-v1', 'ham', 'No let me do the math. Your not good at it.'),
	('UCI-3887', 'uci-sms-v1', 'ham', 'Like a personal sized or what'),
	('UCI-3889', 'uci-sms-v1', 'ham', 'Cab is available.they pick up and drop at door steps.'),
	('UCI-3891', 'uci-sms-v1', 'ham', 'Unlimited texts. Limited minutes.'),
	('UCI-3892', 'uci-sms-v1', 'spam', 'Double Mins & [NUMBER] txts on Orange tariffs. Latest Motorola, SonyEricsson & Nokia with Bluetooth FREE! Call MobileUpd8 on [PHONE] or call2optout/HF8'),
	('UCI-3894', 'uci-sms-v1', 'spam', 'URGENT This is our 2nd attempt to contact U. Your £900 prize from YESTERDAY is still awaiting collection. To claim CALL NOW [PHONE]. ACL[NUMBER]PM'),
	('UCI-3897', 'uci-sms-v1', 'ham', 'Yes. Last practice'),
	('UCI-3901', 'uci-sms-v1', 'ham', 'Ü mean it''s confirmed... I tot they juz say oni... Ok then...'),
	('UCI-3903', 'uci-sms-v1', 'ham', 'That depends. How would you like to be treated? :)'),
	('UCI-3906', 'uci-sms-v1', 'spam', 'Your [NUMBER] account for 07XXXXXXXXX shows 786 unredeemed points. To claim call [PHONE] Identifier code: XXXXX Expires [NUMBER]'),
	('UCI-3911', 'uci-sms-v1', 'ham', 'Serious? What like proper tongued her'),
	('UCI-3918', 'uci-sms-v1', 'ham', 'Ok. C u then.'),
	('UCI-3919', 'uci-sms-v1', 'ham', 'Eh ur laptop got no stock lei... He say mon muz come again to take a look c got a not...'),
	('UCI-3920', 'uci-sms-v1', 'ham', 'No need to ke qi... Ü too bored izzit y suddenly thk of this...'),
	('UCI-3925', 'uci-sms-v1', 'ham', 'Okay lor... Will they still let us go a not ah? Coz they will not know until later. We drop our cards into the box right?'),
	('UCI-3927', 'uci-sms-v1', 'ham', 'As if i wasn''t having enough trouble sleeping.'),
	('UCI-3932', 'uci-sms-v1', 'ham', 'I thk ü gotta go home by urself. Cos i''ll b going out shopping 4 my frens present.'),
	('UCI-3938', 'uci-sms-v1', 'ham', 'They r giving a second chance to rahul dengra.'),
	('UCI-3941', 'uci-sms-v1', 'ham', 'Y ü wan to go there? C doctor?'),
	('UCI-3942', 'uci-sms-v1', 'ham', 'Does daddy have a bb now.'),
	('UCI-3947', 'uci-sms-v1', 'ham', 'I will be gentle princess! We will make sweet gentle love...'),
	('UCI-3948', 'uci-sms-v1', 'ham', 'How u doin baby girl ?? hope u are okay every time I call ure phone is off! I miss u get in touch'),
	('UCI-3949', 'uci-sms-v1', 'ham', 'Sorry, went to bed early, nightnight'),
	('UCI-3955', 'uci-sms-v1', 'spam', 'Refused a loan? Secured or Unsecured? Can''t get credit? Call free now [PHONE] or text back ''help'' & we will!'),
	('UCI-3960', 'uci-sms-v1', 'ham', 'So i could kiss and feel you next to me...'),
	('UCI-3962', 'uci-sms-v1', 'ham', 'I sent lanre fakeye''s Eckankar details to the mail box'),
	('UCI-3966', 'uci-sms-v1', 'ham', 'If e timing can, then i go w u lor...'),
	('UCI-3976', 'uci-sms-v1', 'ham', 'Roger that. We''re probably going to rem in about 20'),
	('UCI-3978', 'uci-sms-v1', 'ham', 'I wish u were here. I feel so alone'),
	('UCI-3992', 'uci-sms-v1', 'spam', '(Bank of Granite issues Strong-Buy) EXPLOSIVE PICK FOR OUR MEMBERS *****UP OVER 300% *********** Nasdaq Symbol CDGT That is a $5.00 per..'),
	('UCI-3996', 'uci-sms-v1', 'ham', 'I love to cuddle! I want to hold you in my strong arms right now...'),
	('UCI-4004', 'uci-sms-v1', 'ham', 'Did you get any gift? This year i didnt get anything. So bad'),
	('UCI-4007', 'uci-sms-v1', 'ham', ', ow u dey.i paid [NUMBER]thousad.i told u would call .'),
	('UCI-4008', 'uci-sms-v1', 'ham', 'IM FINE BABES AINT BEEN UP 2 MUCH THO! SAW SCARY MOVIE YEST ITS QUITE FUNNY! WANT 2MRW AFTERNOON? AT TOWN OR MALL OR SUMTHIN?xx'),
	('UCI-4011', 'uci-sms-v1', 'ham', 'Ha... Then we must walk to everywhere... Cannot take tram. My cousin said can walk to vic market from our hotel'),
	('UCI-4017', 'uci-sms-v1', 'spam', 'You will be receiving this week''s Triple Echo ringtone shortly. Enjoy it!'),
	('UCI-4019', 'uci-sms-v1', 'ham', 'Eek that''s a lot of time especially since American Pie is like 8 minutes long. I can''t stop singing it.'),
	('UCI-4027', 'uci-sms-v1', 'ham', '<#> in mca. But not conform.'),
	('UCI-4037', 'uci-sms-v1', 'spam', 'YOU ARE CHOSEN TO RECEIVE A £350 AWARD! Pls call claim number [PHONE] to collect your award which you are selected to receive as a valued mobile customer.'),
	('UCI-4054', 'uci-sms-v1', 'ham', 'Ya ok, then had dinner?'),
	('UCI-4063', 'uci-sms-v1', 'ham', 'Aight I''ve been set free, think you could text me blake''s address? It occurs to me I''m not quite as sure what I''m doing as I thought I was'),
	('UCI-4064', 'uci-sms-v1', 'ham', 'Hi dear we saw dear. We both are happy. Where you my battery is low'),
	('UCI-4066', 'uci-sms-v1', 'ham', 'Prof: you have passed in all the papers in this sem congrats . . . . Student: Enna kalaachutaarama..!! Prof:???? Gud mrng!'),
	('UCI-4078', 'uci-sms-v1', 'spam', '[CODE]: Kick off a new season with 2wks FREE goals & news to ur mobile! Txt ur club name to [CODE] eg VILLA to [CODE]'),
	('UCI-4083', 'uci-sms-v1', 'ham', 'Hurry home. Soup is DONE!'),
	('UCI-4090', 'uci-sms-v1', 'ham', 'He needs to stop going to bed and make with the fucking dealing'),
	('UCI-4101', 'uci-sms-v1', 'ham', 'If u dun drive then how i go 2 sch.'),
	('UCI-4110', 'uci-sms-v1', 'ham', 'Pls send me your address sir.'),
	('UCI-4116', 'uci-sms-v1', 'ham', 'Where are you ? What do you do ? How can you stand to be away from me ? Doesn''t your heart ache without me ? Don''t you wonder of me ? Don''t you crave me ?'),
	('UCI-4119', 'uci-sms-v1', 'ham', 'Sure thing big man. i have hockey elections at 6, shouldn''t go on longer than an hour though'),
	('UCI-4120', 'uci-sms-v1', 'ham', 'Watch lor. I saw a few swatch one i thk quite ok. Ard 116 but i need 2nd opinion leh...'),
	('UCI-4125', 'uci-sms-v1', 'ham', 'Cool, want me to go to kappa or should I meet you outside mu'),
	('UCI-4131', 'uci-sms-v1', 'ham', 'Me i''m not workin. Once i get job...'),
	('UCI-4137', 'uci-sms-v1', 'ham', 'No need to say anything to me. I know i am an outsider'),
	('UCI-4138', 'uci-sms-v1', 'ham', 'have you ever had one foot before?'),
	('UCI-4142', 'uci-sms-v1', 'ham', 'Leave it wif me lar... Ü wan to carry meh so heavy... Is da num [PHONE] familiar to ü?'),
	('UCI-4148', 'uci-sms-v1', 'ham', 'I can''t wait for cornwall. Hope tonight isn''t too bad as well but it''s rock night shite. Anyway i''m going for a kip now have a good night. Speak to you soon.'),
	('UCI-4151', 'uci-sms-v1', 'ham', 'Haven''t found a way to get another app for your phone, eh ? Will you go to the net cafe ? Did you take that job? Geeee I need you babe. I crave to see you ...'),
	('UCI-4162', 'uci-sms-v1', 'ham', 'i felt so...not any conveying reason.. Ese he... What about me?'),
	('UCI-4166', 'uci-sms-v1', 'ham', 'Its ok, called mom instead have fun'),
	('UCI-4168', 'uci-sms-v1', 'ham', 'Well if I''m that desperate I''ll just call armand again'),
	('UCI-4171', 'uci-sms-v1', 'ham', 'Haven''t heard anything and he''s not answering my texts so I''m guessing he flaked. That said the jb is fantastic'),
	('UCI-4175', 'uci-sms-v1', 'ham', 'Ok... But they said i''ve got wisdom teeth hidden inside n mayb need 2 remove.'),
	('UCI-4188', 'uci-sms-v1', 'ham', 'Hmm ok, i''ll stay for like an hour cos my eye is really sore!'),
	('UCI-4189', 'uci-sms-v1', 'ham', 'Dear got bus directly to calicut'),
	('UCI-4190', 'uci-sms-v1', 'ham', 'Mm umma ask vava also to come tell him can play later together'),
	('UCI-4195', 'uci-sms-v1', 'ham', 'Ok i''m coming home now.'),
	('UCI-4198', 'uci-sms-v1', 'ham', 'Sorry, it''s a lot of friend-of-a-friend stuff, I''m just now about to talk to the actual guy who wants to buy'),
	('UCI-4211', 'uci-sms-v1', 'ham', 'I want kfc its Tuesday. Only buy 2 meals ONLY 2. No gravy. Only 2 Mark. 2!'),
	('UCI-4213', 'uci-sms-v1', 'ham', 'Oi when you gonna ring'),
	('UCI-4215', 'uci-sms-v1', 'ham', 'I attended but nothing is there.'),
	('UCI-4216', 'uci-sms-v1', 'ham', 'Ard 530 like dat lor. We juz meet in mrt station then ü dun haf to come out.'),
	('UCI-4219', 'uci-sms-v1', 'ham', 'Will be office around 4 pm. Now i am going hospital.'),
	('UCI-4221', 'uci-sms-v1', 'ham', 'Anything lor if they all go then i go lor...'),
	('UCI-4231', 'uci-sms-v1', 'ham', 'Have you bookedthe hut? And also your time off? How are you by the way?'),
	('UCI-4244', 'uci-sms-v1', 'spam', 'Show ur colours! Euro [NUMBER] 2-4-1 Offer! Get an England Flag & 3Lions tone on ur phone! Click on the following service message for info!'),
	('UCI-4250', 'uci-sms-v1', 'spam', 'accordingly. I repeat, just text the word ok on your mobile phone and send'),
	('UCI-4251', 'uci-sms-v1', 'ham', 'Loosu go to hospital. De dont let it careless.'),
	('UCI-4253', 'uci-sms-v1', 'ham', 'Omg Joanna is freaking me out. She''s looked thru all my friends to find photos of me. And then she''s asking about stuff on my MySpace which I haven''t even logged on in like a year. :/'),
	('UCI-4254', 'uci-sms-v1', 'ham', 'Send ur birthdate with month and year, I will tel u ur LIFE PARTNER''S name. and the method of calculation. Reply must.'),
	('UCI-4262', 'uci-sms-v1', 'ham', 'Are you plans with your family set in stone ?'),
	('UCI-4267', 'uci-sms-v1', 'ham', '<DECIMAL> m but its not a common car here so its better to buy from china or asia. Or if i find it less expensive. I.ll holla'),
	('UCI-4273', 'uci-sms-v1', 'spam', 'Natalja (25/F) is inviting you to be her friend. Reply YES-440 or NO-440 See her: [LINK] STOP? Send STOP FRND to [CODE]'),
	('UCI-4290', 'uci-sms-v1', 'ham', 'Hey mr whats the name of that bill brison book the one about language and words');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-4303', 'uci-sms-v1', 'ham', 'Are there TA jobs available? Let me know please cos i really need to start working'),
	('UCI-4309', 'uci-sms-v1', 'ham', 'I guess it is useless calling u 4 something important.'),
	('UCI-4322', 'uci-sms-v1', 'ham', 'Hey mr and I are going to the sea view and having a couple of gays I mean games! Give me a bell when ya finish'),
	('UCI-4327', 'uci-sms-v1', 'ham', 'Am only searching for good dual sim mobile pa.'),
	('UCI-4352', 'uci-sms-v1', 'ham', 'Yes. Rent is very expensive so its the way we save.'),
	('UCI-4361', 'uci-sms-v1', 'ham', 'Ü only send me the contents page...'),
	('UCI-4364', 'uci-sms-v1', 'ham', 'I can''t right this second, gotta hit people up first'),
	('UCI-4365', 'uci-sms-v1', 'ham', 'Evry Emotion dsn''t hav Words.Evry Wish dsn''t hav Prayrs.. If u Smile,D World is wit u.Othrwise even d Drop of Tear dsn''t lik 2 Stay wit u.So b happy.. Good morning, keep smiling:-)'),
	('UCI-4375', 'uci-sms-v1', 'ham', 'Me fine..absolutly fine'),
	('UCI-4381', 'uci-sms-v1', 'ham', 'How are you. Just checking up on you'),
	('UCI-4384', 'uci-sms-v1', 'ham', 'yeah sure thing mate haunt got all my stuff sorted but im going sound anyway promoting hex for .by the way who is this? dont know number. Joke'),
	('UCI-4397', 'uci-sms-v1', 'ham', 'Only just got this message, not ignoring you. Yes, i was. Shopping that is'),
	('UCI-4399', 'uci-sms-v1', 'ham', 'When did dad get back.'),
	('UCI-4408', 'uci-sms-v1', 'spam', 'As one of our registered subscribers u can enter the draw 4 a 100 G.B. gift voucher by replying with ENTER. To unsubscribe text STOP'),
	('UCI-4412', 'uci-sms-v1', 'ham', 'You also didnt get na hi hi hi hi hi'),
	('UCI-4414', 'uci-sms-v1', 'ham', 'If i said anything wrong sorry de:-)'),
	('UCI-4421', 'uci-sms-v1', 'ham', 'How have your little darlings been so far this week? Need a coffee run tomo?Can''t believe it''s that time of week already …'),
	('UCI-4427', 'uci-sms-v1', 'ham', 'Just now saw your message.it k da:)'),
	('UCI-4429', 'uci-sms-v1', 'ham', 'So what did the bank say about the money?'),
	('UCI-4433', 'uci-sms-v1', 'ham', '2mro i am not coming to gym machan. Goodnight.'),
	('UCI-4435', 'uci-sms-v1', 'ham', 'Can u look 4 me in da lib i got stuff havent finish yet.'),
	('UCI-4439', 'uci-sms-v1', 'ham', 'How come u got nothing to do?'),
	('UCI-4446', 'uci-sms-v1', 'ham', 'COME BACK TO TAMPA FFFFUUUUUUU'),
	('UCI-4447', 'uci-sms-v1', 'ham', '2 celebrate my b''day, y else?'),
	('UCI-4449', 'uci-sms-v1', 'ham', 'Please tell me you have some of that special stock you were talking about'),
	('UCI-4450', 'uci-sms-v1', 'ham', 'I sent them. Do you like?'),
	('UCI-4452', 'uci-sms-v1', 'ham', 'Awesome, be there in a minute'),
	('UCI-4453', 'uci-sms-v1', 'ham', 'And that is the problem. You walk around in "julianaland" oblivious to what is going on around you. I say the same things constantly and they go in one ear and out the other while you go off doing whatever you want to do. It''s not that you don''t know why I''m upset--it''s that you don''t listen when i tell you WHAT is going to upset me. Then you want to be surprised when I''m mad.'),
	('UCI-4458', 'uci-sms-v1', 'ham', 'If you want to mapquest it or something look up "usf dogwood drive", that''s the tiny street where the parking lot is'),
	('UCI-4468', 'uci-sms-v1', 'ham', 'Hey u still at the gym?'),
	('UCI-4470', 'uci-sms-v1', 'ham', 'Much better now thanks lol'),
	('UCI-4472', 'uci-sms-v1', 'ham', 'Lemme know when I can swing by and pick up, I''m free basically any time after 1 all this semester'),
	('UCI-4473', 'uci-sms-v1', 'ham', 'Wa... U so efficient... Gee... Thanx...'),
	('UCI-4482', 'uci-sms-v1', 'ham', 'Y cant u try new invention to fly..i''m not joking.,'),
	('UCI-4483', 'uci-sms-v1', 'ham', 'No..its ful of song lyrics..'),
	('UCI-4493', 'uci-sms-v1', 'ham', 'My friend, she''s studying at warwick, we''ve planned to go shopping and to concert tmw, but it may be canceled, havn''t seen for ages, yeah we should get together sometime!'),
	('UCI-4495', 'uci-sms-v1', 'ham', 'LOL .. *grins* .. I''m not babe, but thanks for thinking of me!'),
	('UCI-4496', 'uci-sms-v1', 'ham', 'Man this bus is so so so slow. I think you''re gonna get there before me'),
	('UCI-4500', 'uci-sms-v1', 'spam', 'Latest Nokia Mobile or iPOD MP3 Player +£400 proze GUARANTEED! Reply with: WIN to [CODE] now! Norcorp Ltd.£1,50/Mtmsgrcvd18+'),
	('UCI-4504', 'uci-sms-v1', 'ham', 'Wot is u up 2 then bitch?'),
	('UCI-4506', 'uci-sms-v1', 'ham', 'She told to hr that he want posting in chennai:)because i''m working here:)'),
	('UCI-4510', 'uci-sms-v1', 'ham', 'Not able to do anything.'),
	('UCI-4512', 'uci-sms-v1', 'ham', 'This weekend is fine (an excuse not to do too much decorating)'),
	('UCI-4524', 'uci-sms-v1', 'ham', 'DO U WANT 2 MEET UP 2MORRO'),
	('UCI-4529', 'uci-sms-v1', 'ham', 'Understand. his loss is my gain :) so do you work? School?'),
	('UCI-4531', 'uci-sms-v1', 'ham', 'Hiya, probably coming home * weekend after next'),
	('UCI-4552', 'uci-sms-v1', 'ham', '"Hey! do u fancy meetin me at 4 at cha - hav a lil beverage on me. if not txt or ring me and we can meet up l8r. quite tired got in at 3 v.pist ;) love Pete x x x"'),
	('UCI-4554', 'uci-sms-v1', 'ham', '"SYMPTOMS" when U are in love: "1.U like listening songs 2.U get stopped where u see the name of your beloved 3.U won''t get angry when your'),
	('UCI-4568', 'uci-sms-v1', 'ham', 'Should i buy him a blackberry bold 2 or torch. Should i buy him new or used. Let me know. Plus are you saying i should buy the <#> g wifi ipad. And what are you saying about the about the <#> g?'),
	('UCI-4572', 'uci-sms-v1', 'spam', 'Wanna have a laugh? Try CHIT-CHAT on your mobile now! Logon by txting the word: CHAT and send it to No: [NUMBER] CM PO Box [NUMBER] London W1A 6ZF 16+ 118p/msg rcvd'),
	('UCI-4573', 'uci-sms-v1', 'ham', '"CHA QUITEAMUZING THAT''SCOOL BABE,PROBPOP IN & CU SATTHEN HUNNY 4BREKKIE! LOVE JEN XXX. PSXTRA LRG PORTIONS 4 ME PLEASE "'),
	('UCI-4590', 'uci-sms-v1', 'ham', 'I wanted to wish you a Happy New Year and I wanted to talk to you about some legal advice to do with when Gary and I split but in person. I''ll make a trip to Ptbo for that. I hope everything is good with you babe and I love ya :)'),
	('UCI-4600', 'uci-sms-v1', 'ham', 'I''m stuck in da middle of da row on da right hand side of da lt...'),
	('UCI-4607', 'uci-sms-v1', 'ham', 'I need an 8th but I''m off campus atm, could I pick up in an hour or two?'),
	('UCI-4617', 'uci-sms-v1', 'spam', 'Sunshine Quiz! Win a super Sony DVD recorder if you canname the capital of Australia? Text MQUIZ to [CODE]. B'),
	('UCI-4622', 'uci-sms-v1', 'ham', 'THIS IS A LONG FUCKIN SHOWR'),
	('UCI-4637', 'uci-sms-v1', 'ham', 'How come i din c ü... Yup i cut my hair...'),
	('UCI-4638', 'uci-sms-v1', 'ham', 'K k pa Had your lunch aha.'),
	('UCI-4643', 'uci-sms-v1', 'ham', 'Havent.'),
	('UCI-4644', 'uci-sms-v1', 'spam', 'You are being ripped off! Get your mobile content from [LINK] call [PHONE] poly/true/Pix/Ringtones/Games six downloads for only 3'),
	('UCI-4649', 'uci-sms-v1', 'ham', 'God created gap btwn ur fingers so dat sum1 vry special will fill those gaps by holding ur hands.. Now plz dont ask y he created so much gap between legs !!!'),
	('UCI-4660', 'uci-sms-v1', 'ham', 'This message is from a great Doctor in India:-): 1) Do not drink APPY FIZZ. It contains Cancer causing age'),
	('UCI-4665', 'uci-sms-v1', 'ham', 'No. Yes please. Been swimming?'),
	('UCI-4670', 'uci-sms-v1', 'ham', 'IM REALY SOZ IMAT MY MUMS 2NITE WHAT ABOUT 2MORO'),
	('UCI-4678', 'uci-sms-v1', 'ham', 'Ü ready then call me...'),
	('UCI-4705', 'uci-sms-v1', 'ham', 'Mmmmmmm *snuggles into you* ...*deep contented sigh* ... *whispers* ... I fucking love you so much I can barely stand it ...'),
	('UCI-4706', 'uci-sms-v1', 'ham', 'Yar but they say got some error.'),
	('UCI-4708', 'uci-sms-v1', 'ham', 'Wow so healthy. Old airport rd lor. Cant thk of anything else. But i''ll b bathing my dog later.'),
	('UCI-4709', 'uci-sms-v1', 'ham', 'Wif my family booking tour package.'),
	('UCI-4711', 'uci-sms-v1', 'ham', 'Haha awesome, I might need to take you up on that, what you doin tonight?'),
	('UCI-4714', 'uci-sms-v1', 'ham', 'Thats cool princess! I will cover your face in hot sticky cum :)'),
	('UCI-4722', 'uci-sms-v1', 'ham', 'Forgot to tell ü smth.. Can ü like number the sections so that it''s clearer..'),
	('UCI-4723', 'uci-sms-v1', 'ham', 'Yup. Anything lor, if u dun wan it''s ok...'),
	('UCI-4750', 'uci-sms-v1', 'ham', 'The beauty of life is in next second.. which hides thousands of secrets. I wish every second will be wonderful in ur life...!! gud n8'),
	('UCI-4751', 'uci-sms-v1', 'ham', 'Thanx u darlin!im cool thanx. A few bday drinks 2 nite. 2morrow off! Take care c u soon.xxx'),
	('UCI-4754', 'uci-sms-v1', 'ham', 'Well boy am I glad G wasted all night at applebees for nothing'),
	('UCI-4755', 'uci-sms-v1', 'spam', '[LINK] (Get lots of cash this weekend!) [LINK] Dear Welcome to the weekend We have got our biggest and best EVER cash give away!! These..'),
	('UCI-4767', 'uci-sms-v1', 'ham', 'if you text on your way to cup stop that should work. And that should be BUS'),
	('UCI-4788', 'uci-sms-v1', 'ham', 'Holy living christ what is taking you so long'),
	('UCI-4795', 'uci-sms-v1', 'ham', 'Or u ask they all if next sat can a not. If all of them can make it then i''m ok lor.'),
	('UCI-4797', 'uci-sms-v1', 'ham', 'Saw Guys and Dolls last night with Patrick Swayze it was great'),
	('UCI-4798', 'uci-sms-v1', 'spam', 'URGENT This is our 2nd attempt to contact U. Your £900 prize from YESTERDAY is still awaiting collection. To claim CALL NOW [PHONE]'),
	('UCI-4809', 'uci-sms-v1', 'spam', 'PRIVATE! Your [NUMBER] Account Statement for [CODE]****7 shows 786 unredeemed Bonus Points. To claim call [PHONE] Identifier Code: [CODE] Expires [NUMBER]'),
	('UCI-4812', 'uci-sms-v1', 'ham', 'Honey, can you pls find out how much they sell Predicte in Nigeria. And how many times can it be used. Its very important to have a reply before monday'),
	('UCI-4822', 'uci-sms-v1', 'spam', 'Check Out Choose Your Babe Videos @ sms.shsex.netUN fgkslpoPW fgkslpo'),
	('UCI-4823', 'uci-sms-v1', 'ham', 'Im good! I have been thinking about you...'),
	('UCI-4827', 'uci-sms-v1', 'ham', 'I am going to sleep. I am tired of travel.'),
	('UCI-4835', 'uci-sms-v1', 'spam', 'New Mobiles from [NUMBER], MUST GO! Txt: NOKIA to No: [CODE] & collect yours today! From ONLY £1. [LINK] 2optout 087187262701.50gbp/mtmsg18 TXTAUCTION.'),
	('UCI-4838', 'uci-sms-v1', 'ham', 'Yay can''t wait to party together!'),
	('UCI-4848', 'uci-sms-v1', 'ham', 'Pls help me tell Ashley that i cant find her number oh'),
	('UCI-4853', 'uci-sms-v1', 'ham', 'Gain the rights of a wife.dont demand it.i am trying as husband too.Lets see'),
	('UCI-4854', 'uci-sms-v1', 'ham', 'I liked your new house'),
	('UCI-4855', 'uci-sms-v1', 'ham', 'I''m fine. Hope you are also'),
	('UCI-4864', 'uci-sms-v1', 'spam', '**FREE MESSAGE**Thanks for using the Auction Subscription Service. 18 . 150p/MSGRCVD 2 Skip an Auction txt OUT. 2 Unsubscribe txt STOP CustomerCare [PHONE]'),
	('UCI-4867', 'uci-sms-v1', 'ham', 'I''m really sorry I lit your hair on fire'),
	('UCI-4877', 'uci-sms-v1', 'ham', 'I know dat feelin had it with Pete! Wuld get with em , nuther place nuther time mayb?'),
	('UCI-4878', 'uci-sms-v1', 'spam', 'lyricalladie(21/F) is inviting you to be her friend. Reply YES-910 or NO-910. See her: [LINK] STOP? Send STOP FRND to [CODE]'),
	('UCI-4888', 'uci-sms-v1', 'ham', 'Or just do that 6times'),
	('UCI-4892', 'uci-sms-v1', 'ham', 'Sounds like there could be a lot of time spent in that chastity device boy ... *grins* ... Or take your beatings like a good dog. Going to lounge in a nice long bath now ?'),
	('UCI-4895', 'uci-sms-v1', 'ham', 'Send me the new number');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-4901', 'uci-sms-v1', 'ham', 'Haha, that was the first person I was gonna ask'),
	('UCI-4902', 'uci-sms-v1', 'spam', 'ou are guaranteed the latest Nokia Phone, a 40GB iPod MP3 player or a £500 prize! Txt word: COLLECT to No: [CODE]! IBHltd LdnW15H 150p/Mtmsgrcvd18'),
	('UCI-4903', 'uci-sms-v1', 'ham', 'Taka lor. Wat time u wan 2 come n look 4 us?'),
	('UCI-4904', 'uci-sms-v1', 'spam', '* FREE* POLYPHONIC RINGTONE Text SUPER to [CODE] to get your FREE POLY TONE of the week now! 16 SN PoBox202 NR31 7ZS subscription 450pw'),
	('UCI-4908', 'uci-sms-v1', 'ham', 'Will you come online today night'),
	('UCI-4909', 'uci-sms-v1', 'ham', 'Then anything special?'),
	('UCI-4911', 'uci-sms-v1', 'ham', 'Will do. Have a good day'),
	('UCI-4913', 'uci-sms-v1', 'ham', 'Love that holiday Monday feeling even if I have to go to the dentists in an hour'),
	('UCI-4914', 'uci-sms-v1', 'ham', 'I am on the way to tirupur.'),
	('UCI-4917', 'uci-sms-v1', 'ham', 'We took hooch for a walk toaday and i fell over! Splat! Grazed my knees and everything! Should have stayed at home! See you tomorrow!'),
	('UCI-4928', 'uci-sms-v1', 'ham', 'Oh yes, why is it like torture watching england?'),
	('UCI-4930', 'uci-sms-v1', 'ham', 'Just hopeing that wasn''t too pissed up to remember and has gone off to his sisters or something!'),
	('UCI-4936', 'uci-sms-v1', 'ham', 'Hey do you want anything to buy:)'),
	('UCI-4938', 'uci-sms-v1', 'ham', 'K..k.:)congratulation ..'),
	('UCI-4948', 'uci-sms-v1', 'ham', 'I''m already back home so no probably not'),
	('UCI-4951', 'uci-sms-v1', 'ham', 'I am in bus on the way to calicut'),
	('UCI-4958', 'uci-sms-v1', 'ham', 'Ahhhh...just woken up!had a bad dream about u tho,so i dont like u right now :) i didnt know anything about comedy night but i guess im up for it.'),
	('UCI-4971', 'uci-sms-v1', 'ham', 'I will cme i want to go to hos 2morow. After that i wil cme. This what i got from her dear what to do. She didnt say any time'),
	('UCI-4974', 'uci-sms-v1', 'ham', 'I''m fine. Hope you are good. Do take care.'),
	('UCI-4985', 'uci-sms-v1', 'ham', 'Networking job is there.'),
	('UCI-4986', 'uci-sms-v1', 'spam', 'goldviking (29/M) is inviting you to be his friend. Reply YES-762 or NO-762 See him: [LINK] STOP? Send STOP FRND to [CODE]'),
	('UCI-4987', 'uci-sms-v1', 'ham', 'Dont let studying stress you out. L8r.'),
	('UCI-4989', 'uci-sms-v1', 'ham', 'No rushing. I''m not working. I''m in school so if we rush we go hungry.'),
	('UCI-4997', 'uci-sms-v1', 'ham', 'Just looked it up and addie goes back Monday, sucks to be her'),
	('UCI-5002', 'uci-sms-v1', 'ham', 'Well its not like you actually called someone a punto. That woulda been worse.'),
	('UCI-5008', 'uci-sms-v1', 'ham', 'ILL B DOWN SOON'),
	('UCI-5015', 'uci-sms-v1', 'ham', 'Uncle G, just checking up on you. Do have a rewarding month'),
	('UCI-5029', 'uci-sms-v1', 'spam', 'PRIVATE! Your [NUMBER] Account Statement for shows 800 un-redeemed S.I.M. points. Call [PHONE] Identifier Code:4xx26 Expires [NUMBER]'),
	('UCI-5030', 'uci-sms-v1', 'ham', 'Go chase after her and run her over while she''s crossing the street'),
	('UCI-5033', 'uci-sms-v1', 'ham', 'Hey... Very inconvenient for your sis a not huh?'),
	('UCI-5035', 'uci-sms-v1', 'ham', '* Was really good to see you the other day dudette, been missing you!'),
	('UCI-5037', 'uci-sms-v1', 'ham', 'How many times i told in the stage all use to laugh. You not listen aha.'),
	('UCI-5040', 'uci-sms-v1', 'ham', 'Thanks for being there for me just to talk to on saturday. You are very dear to me. I cherish having you as a brother and role model.'),
	('UCI-5041', 'uci-sms-v1', 'ham', 'Pls clarify back if an open return ticket that i have can be preponed for me to go back to kerala.'),
	('UCI-5042', 'uci-sms-v1', 'spam', 'Natalie (20/F) is inviting you to be her friend. Reply YES-165 or NO-165 See her: [LINK] STOP? Send STOP FRND to [CODE]'),
	('UCI-5045', 'uci-sms-v1', 'ham', 'O ic lol. Should play 9 doors sometime yo'),
	('UCI-5049', 'uci-sms-v1', 'ham', 'Hmmm.still we dont have opener?'),
	('UCI-5050', 'uci-sms-v1', 'ham', 'Yeah so basically any time next week you can get away from your mom & get up before 3'),
	('UCI-5053', 'uci-sms-v1', 'ham', 'With my sis lor... We juz watched italian job.'),
	('UCI-5059', 'uci-sms-v1', 'ham', 'Hey next sun [NUMBER] there''s a basic yoga course... at bugis... We can go for that... Pilates intro next sat.... Tell me what time you r free'),
	('UCI-5066', 'uci-sms-v1', 'ham', 'I dunno lei... Like dun haf...'),
	('UCI-5069', 'uci-sms-v1', 'spam', '[PHONE]=£450 UK Break AccommodationVouchers terms & conditions apply. 2 claim you mustprovide your claim number which is [CODE]'),
	('UCI-5073', 'uci-sms-v1', 'ham', 'As in different styles?'),
	('UCI-5074', 'uci-sms-v1', 'spam', 'WIN a £200 Shopping spree every WEEK Starting NOW. 2 play text STORE to [CODE]. SkilGme. TsCs[NUMBER] 1Winawk! age16 £1.50perweeksub.'),
	('UCI-5077', 'uci-sms-v1', 'spam', 'This is the 2nd attempt to contract U, you have won this weeks top prize of either £1000 cash or £200 prize. Just call [PHONE]'),
	('UCI-5082', 'uci-sms-v1', 'ham', '"Keep ur problems in ur heart, b''coz nobody will fight for u. Only u & u have to fight for ur self & win the battle. -VIVEKANAND- G 9t.. SD..'),
	('UCI-5083', 'uci-sms-v1', 'ham', 'Yeah, give me a call if you''ve got a minute'),
	('UCI-5091', 'uci-sms-v1', 'ham', 'I wont do anything de.'),
	('UCI-5095', 'uci-sms-v1', 'ham', 'My fri ah... Okie lor,goin 4 my drivin den go shoppin after tt...'),
	('UCI-5097', 'uci-sms-v1', 'ham', 'Hi Shanil,Rakhesh here.thanks,i have exchanged the uncut diamond stuff.leaving back. Excellent service by Dino and Prem.'),
	('UCI-5102', 'uci-sms-v1', 'ham', 'Ah, well that confuses things, doesnt it? I thought was friends with now. Maybe i did the wrong thing but i already sort of invited -tho he may not come cos of money.'),
	('UCI-5105', 'uci-sms-v1', 'spam', 'This msg is for your mobile content order It has been resent as previous attempt failed due to network error Queries to [EMAIL]'),
	('UCI-5109', 'uci-sms-v1', 'ham', 'Ding me on ya break fassyole! Blacko from londn'),
	('UCI-5110', 'uci-sms-v1', 'ham', 'I REALLY NEED 2 KISS U I MISS U MY BABY FROM UR BABY 4EVA'),
	('UCI-5112', 'uci-sms-v1', 'ham', 'Oh you got many responsibilities.'),
	('UCI-5123', 'uci-sms-v1', 'spam', 'PRIVATE! Your [NUMBER] Account Statement for 078'),
	('UCI-5125', 'uci-sms-v1', 'ham', '"NOT ENUFCREDEIT TOCALL.SHALL ILEAVE UNI AT 6 +GET A BUS TO YOR HOUSE?"'),
	('UCI-5126', 'uci-sms-v1', 'ham', 'Hi Chikku, send some nice msgs'),
	('UCI-5137', 'uci-sms-v1', 'ham', 'Sday only joined.so training we started today:)'),
	('UCI-5140', 'uci-sms-v1', 'spam', 'YOU VE WON! Your 4* Costa Del Sol Holiday or £5000 await collection. Call [PHONE] Now toClaim. SAE, TC s, POBox334, Stockport, SK38xh, Cost£1.50/pm, Max10mins'),
	('UCI-5159', 'uci-sms-v1', 'ham', 'Sir, I need Velusamy sir''s date of birth and company bank facilities details.'),
	('UCI-5170', 'uci-sms-v1', 'ham', 'Oh did you charge camera'),
	('UCI-5175', 'uci-sms-v1', 'ham', 'Aight, text me tonight and we''ll see what''s up'),
	('UCI-5203', 'uci-sms-v1', 'spam', 'Call Germany for only 1 pence per minute! Call from a fixed line via access number [PHONE]. No prepayment. Direct access! [LINK]'),
	('UCI-5224', 'uci-sms-v1', 'ham', 'Jane babes not goin 2 wrk, feel ill after lst nite. Foned in already cover 4 me chuck.:-)'),
	('UCI-5227', 'uci-sms-v1', 'ham', '"OH FUCK. JUSWOKE UP IN A BED ON A BOATIN THE DOCKS. SLEPT WID 25 YEAR OLD. SPINOUT! GIV U DA GOSSIP L8R. XXX"'),
	('UCI-5231', 'uci-sms-v1', 'spam', 'PRIVATE! Your [NUMBER] Account Statement for <fone no> shows 800 un-redeemed S. I. M. points. Call [PHONE] Identifier Code: [CODE] Expires [NUMBER]'),
	('UCI-5243', 'uci-sms-v1', 'ham', 'Gud gud..k, chikku tke care.. sleep well gud nyt'),
	('UCI-5246', 'uci-sms-v1', 'ham', 'Of course ! Don''t tease me ... You know I simply must see ! *grins* ... Do keep me posted my prey ... *loving smile* *devouring kiss*'),
	('UCI-5257', 'uci-sms-v1', 'ham', 'I didnt get anything da'),
	('UCI-5258', 'uci-sms-v1', 'ham', 'Ok... Sweet dreams...'),
	('UCI-5262', 'uci-sms-v1', 'ham', 'Can help u swoop by picking u up from wherever ur other birds r meeting if u want.'),
	('UCI-5279', 'uci-sms-v1', 'ham', 'Dunno leh cant remember mayb lor. So wat time r we meeting tmr?'),
	('UCI-5286', 'uci-sms-v1', 'ham', 'Yeah, probably here for a while'),
	('UCI-5313', 'uci-sms-v1', 'ham', 'yeah, that''s what I was thinking'),
	('UCI-5315', 'uci-sms-v1', 'ham', 'Here got ur favorite oyster... N got my favorite sashimi... Ok lar i dun say already... Wait ur stomach start rumbling...'),
	('UCI-5322', 'uci-sms-v1', 'ham', 'Kothi print out marandratha.'),
	('UCI-5323', 'uci-sms-v1', 'ham', 'But we havent got da topic yet rite?'),
	('UCI-5333', 'uci-sms-v1', 'ham', 'Dude im no longer a pisces. Im an aquarius now.'),
	('UCI-5336', 'uci-sms-v1', 'ham', 'Neither [in sterm voice] - i''m studying. All fine with me! Not sure the thing will be resolved, tho. Anyway. Have a fab hols'),
	('UCI-5346', 'uci-sms-v1', 'ham', 'No go. No openings for that room ''til after thanksgiving without an upcharge.'),
	('UCI-5347', 'uci-sms-v1', 'ham', 'When you guys planning on coming over?'),
	('UCI-5354', 'uci-sms-v1', 'ham', 'Yup it''s at paragon... I havent decided whether 2 cut yet... Hee...'),
	('UCI-5358', 'uci-sms-v1', 'ham', 'Living is very simple.. Loving is also simple.. Laughing is too simple.. Winning is tooo simple.. But, Being ''SIMPLE'' is very difficult...;-) :-)'),
	('UCI-5366', 'uci-sms-v1', 'ham', 'I think your mentor is , but not 100 percent sure.'),
	('UCI-5367', 'uci-sms-v1', 'spam', 'Call [PHONE] and send our girls into erotic ecstacy. Just 60p/min. To stop texts call [PHONE] (nat rate)'),
	('UCI-5375', 'uci-sms-v1', 'ham', 'Ok., is any problem to u frm him? Wats matter?'),
	('UCI-5380', 'uci-sms-v1', 'spam', 'The current leading bid is 151. To pause this auction send OUT. Customer Care: [PHONE]'),
	('UCI-5384', 'uci-sms-v1', 'spam', 'You have 1 new message. Call [PHONE]'),
	('UCI-5387', 'uci-sms-v1', 'ham', 'How are you babes. Hope your doing ok. I had a shit nights sleep. I fell asleep at 5.I''m knackered and i''m dreading work tonight. What are thou upto tonight. X'),
	('UCI-5400', 'uci-sms-v1', 'ham', 'That''s necessarily respectful'),
	('UCI-5413', 'uci-sms-v1', 'ham', 'Daddy, shu shu is looking 4 u... U wan me 2 tell him u''re not in singapore or wat?'),
	('UCI-5419', 'uci-sms-v1', 'ham', 'My slave! I want you to take 2 or 3 pictures of yourself today in bright light on your cell phone! Bright light!'),
	('UCI-5424', 'uci-sms-v1', 'ham', 'Hi elaine, is today''s meeting confirmed?'),
	('UCI-5432', 'uci-sms-v1', 'ham', 'Er yeah, i will b there at [NUMBER], sorry! Just tell me which pub/cafe to sit in and come wen u can'),
	('UCI-5434', 'uci-sms-v1', 'ham', 'If I was I wasn''t paying attention'),
	('UCI-5439', 'uci-sms-v1', 'ham', 'Mode men or have you left.'),
	('UCI-5442', 'uci-sms-v1', 'ham', 'Hey i''ve booked the 2 lessons on sun liao...'),
	('UCI-5444', 'uci-sms-v1', 'ham', 'By the way, make sure u get train to worc foregate street not shrub hill. Have fun night x'),
	('UCI-5454', 'uci-sms-v1', 'ham', 'Just sing HU. I think its also important to find someone female that know the place well preferably a citizen that is also smart to help you navigate through. Even things like choosing a phone plan require guidance. When in doubt ask especially girls.');
INSERT INTO public.messages (id, dataset_version, label, text) VALUES
	('UCI-5457', 'uci-sms-v1', 'ham', 'Im just wondering what your doing right now?'),
	('UCI-5464', 'uci-sms-v1', 'ham', 'Ok i thk i got it. Then u wan me 2 come now or wat?'),
	('UCI-5481', 'uci-sms-v1', 'ham', 'No probably <#> %.'),
	('UCI-5494', 'uci-sms-v1', 'ham', 'U studying in sch or going home? Anyway i''ll b going 2 sch later.'),
	('UCI-5497', 'uci-sms-v1', 'ham', 'Cool, we shall go and see, have to go to tip anyway. Are you at home, got something to drop in later? So lets go to town tonight! Maybe mum can take us in.'),
	('UCI-5501', 'uci-sms-v1', 'ham', 'Why did I wake up on my own >:('),
	('UCI-5510', 'uci-sms-v1', 'ham', 'I want to be inside you every night...'),
	('UCI-5511', 'uci-sms-v1', 'ham', 'Machan you go to gym tomorrow, i wil come late goodnight.'),
	('UCI-5514', 'uci-sms-v1', 'ham', 'It''s reassuring, in this crazy world.'),
	('UCI-5522', 'uci-sms-v1', 'ham', 'Can you pls send me that company name. In saibaba colany'),
	('UCI-5523', 'uci-sms-v1', 'ham', 'No. I dont want to hear anything'),
	('UCI-5528', 'uci-sms-v1', 'ham', 'I want to tell you how bad I feel that basically the only times I text you lately are when I need drugs'),
	('UCI-5531', 'uci-sms-v1', 'ham', 'Its just the effect of irritation. Just ignore it'),
	('UCI-5533', 'uci-sms-v1', 'ham', 'I think that tantrum''s finished so yeah I''ll be by at some point'),
	('UCI-5534', 'uci-sms-v1', 'ham', 'Compliments to you. Was away from the system. How your side.'),
	('UCI-5546', 'uci-sms-v1', 'ham', 'U still havent got urself a jacket ah?'),
	('UCI-5551', 'uci-sms-v1', 'ham', 'No, I was trying it all weekend ;V'),
	('UCI-5563', 'uci-sms-v1', 'ham', 'Anything lor. Juz both of us lor.'),
	('UCI-5573', 'uci-sms-v1', 'ham', 'The guy did some bitching but I acted like i''d be interested in buying something else next week and he gave it to us for free');


--
-- Data for Name: model_versions; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.model_versions (version, dataset_version, default_model, low, high, report) VALUES
	('v1', 'uci-sms-v1', 'logreg', 0.1, 0.9, '{"rules": {"test": {"ham": {"signs": {"link": 3, "problem": 1, "urgency": 3, "otp_request": 1, "impersonation": 10}, "levels": {"low": 860, "uncertain": 17, "insufficient": 23}, "warned": 1, "messages": 900, "recommendations": {"review": 40, "no_action": 859, "verify_source": 1}}, "spam": {"signs": {"link": 22, "prize": 41, "problem": 1, "urgency": 25, "impersonation": 5, "money_transfer": 1}, "levels": {"low": 7, "high": 97, "uncertain": 15}, "warned": 42, "messages": 119, "recommendations": {"review": 12, "caution": 58, "no_action": 7, "verify_source": 3, "caution_verify": 39}}, "bands": {"nb": {"low": {"ham": 854, "spam": 8}, "high": {"ham": 0, "spam": 90}, "uncertain": {"ham": 23, "spam": 21}, "insufficient": {"ham": 23, "spam": 0}}, "svm": {"low": {"ham": 863, "spam": 7}, "high": {"ham": 0, "spam": 95}, "uncertain": {"ham": 14, "spam": 17}, "insufficient": {"ham": 23, "spam": 0}}, "logreg": {"low": {"ham": 860, "spam": 7}, "high": {"ham": 0, "spam": 97}, "uncertain": {"ham": 17, "spam": 15}, "insufficient": {"ham": 23, "spam": 0}}}}, "model": "logreg", "ruleset": "v2", "validation": {"ham": {"signs": {"urgency": 2, "impersonation": 5}, "levels": {"low": 866, "uncertain": 6, "insufficient": 28}, "warned": 0, "messages": 900, "recommendations": {"review": 34, "no_action": 866}}, "spam": {"signs": {"link": 28, "prize": 19, "urgency": 5, "impersonation": 9}, "levels": {"low": 1, "high": 102, "uncertain": 16}, "warned": 20, "messages": 119, "recommendations": {"review": 15, "caution": 83, "no_action": 1, "verify_source": 1, "caution_verify": 19}}, "bands": {"nb": {"low": {"ham": 855, "spam": 1}, "high": {"ham": 0, "spam": 97}, "uncertain": {"ham": 17, "spam": 21}, "insufficient": {"ham": 28, "spam": 0}}, "svm": {"low": {"ham": 865, "spam": 0}, "high": {"ham": 0, "spam": 104}, "uncertain": {"ham": 7, "spam": 15}, "insufficient": {"ham": 28, "spam": 0}}, "logreg": {"low": {"ham": 866, "spam": 1}, "high": {"ham": 0, "spam": 102}, "uncertain": {"ham": 6, "spam": 16}, "insufficient": {"ham": 28, "spam": 0}}}}}, "timing": {"models": {"nb": {"features": 8349, "fit_seconds": 1.082376, "score_ms_p50": 0.054151, "score_ms_p95": 0.155184}, "svm": {"features": 8349, "fit_seconds": 1.064115, "score_ms_p50": 0.043092, "score_ms_p95": 0.104033}, "logreg": {"features": 8349, "fit_seconds": 1.346969, "score_ms_p50": 0.043377, "score_ms_p95": 0.106609}}, "search_seconds": 2.146836}, "metrics": {"seed": 42, "test": {"spam": 119, "models": {"nb": {"fpr": 0.002222, "ci95": {"fpr": [0.0, 0.005606], "recall": [0.7625, 0.928116], "macro_f1": [0.919964, 0.976111], "precision": [0.941843, 1.0]}, "bands": {"low": {"ham": 868, "spam": 8}, "high": {"ham": 0, "spam": 90}, "uncertain": {"ham": 32, "spam": 21}}, "recall": 0.865546, "accuracy": 0.982336, "macro_f1": 0.95486, "confusion": {"fn": 16, "fp": 2, "tn": 898, "tp": 103}, "precision": 0.980952, "calibration": {"ece": 0.007201, "bins": [{"count": 876, "observed": 0.009132, "predicted": 0.007276}, {"count": 18, "observed": 0.166667, "predicted": 0.144636}, {"count": 9, "observed": 0.111111, "predicted": 0.239008}, {"count": 5, "observed": 0.4, "predicted": 0.358779}, {"count": 6, "observed": 0.333333, "predicted": 0.439124}, {"count": 5, "observed": 0.8, "predicted": 0.542797}, {"count": 3, "observed": 1.0, "predicted": 0.637691}, {"count": 1, "observed": 1.0, "predicted": 0.714994}, {"count": 6, "observed": 0.833333, "predicted": 0.846046}, {"count": 90, "observed": 1.0, "predicted": 0.993464}], "brier": 0.016062}, "average_cost": 0.13052, "threshold_curve": [{"fpr": 0.135556, "recall": 0.957983, "macro_f1": 0.783397, "precision": 0.483051, "threshold": 0.02}, {"fpr": 0.072222, "recall": 0.94958, "macro_f1": 0.860081, "precision": 0.634831, "threshold": 0.04}, {"fpr": 0.052222, "recall": 0.941176, "macro_f1": 0.887537, "precision": 0.704403, "threshold": 0.06}, {"fpr": 0.04, "recall": 0.932773, "macro_f1": 0.904878, "precision": 0.755102, "threshold": 0.08}, {"fpr": 0.035556, "recall": 0.932773, "macro_f1": 0.912403, "precision": 0.776224, "threshold": 0.1}, {"fpr": 0.031111, "recall": 0.92437, "macro_f1": 0.917628, "precision": 0.797101, "threshold": 0.12}, {"fpr": 0.031111, "recall": 0.92437, "macro_f1": 0.917628, "precision": 0.797101, "threshold": 0.14}, {"fpr": 0.023333, "recall": 0.915966, "macro_f1": 0.929087, "precision": 0.838462, "threshold": 0.16}, {"fpr": 0.02, "recall": 0.907563, "macro_f1": 0.932729, "precision": 0.857143, "threshold": 0.18}, {"fpr": 0.018889, "recall": 0.907563, "macro_f1": 0.934819, "precision": 0.864, "threshold": 0.2}, {"fpr": 0.016667, "recall": 0.907563, "macro_f1": 0.939043, "precision": 0.878049, "threshold": 0.22}, {"fpr": 0.013333, "recall": 0.907563, "macro_f1": 0.94549, "precision": 0.9, "threshold": 0.24}, {"fpr": 0.012222, "recall": 0.89916, "macro_f1": 0.945091, "precision": 0.90678, "threshold": 0.26}, {"fpr": 0.01, "recall": 0.89916, "macro_f1": 0.949496, "precision": 0.922414, "threshold": 0.28}, {"fpr": 0.01, "recall": 0.89916, "macro_f1": 0.949496, "precision": 0.922414, "threshold": 0.3}, {"fpr": 0.01, "recall": 0.89916, "macro_f1": 0.949496, "precision": 0.922414, "threshold": 0.32}, {"fpr": 0.008889, "recall": 0.89916, "macro_f1": 0.951722, "precision": 0.930435, "threshold": 0.34}, {"fpr": 0.007778, "recall": 0.890756, "macro_f1": 0.951359, "precision": 0.938053, "threshold": 0.36}, {"fpr": 0.006667, "recall": 0.890756, "macro_f1": 0.953617, "precision": 0.946429, "threshold": 0.38}, {"fpr": 0.006667, "recall": 0.882353, "macro_f1": 0.950991, "precision": 0.945946, "threshold": 0.4}, {"fpr": 0.005556, "recall": 0.882353, "macro_f1": 0.953264, "precision": 0.954545, "threshold": 0.42}, {"fpr": 0.003333, "recall": 0.87395, "macro_f1": 0.95521, "precision": 0.971963, "threshold": 0.44}, {"fpr": 0.002222, "recall": 0.87395, "macro_f1": 0.957534, "precision": 0.981132, "threshold": 0.46}, {"fpr": 0.002222, "recall": 0.865546, "macro_f1": 0.95486, "precision": 0.980952, "threshold": 0.48}, {"fpr": 0.002222, "recall": 0.865546, "macro_f1": 0.95486, "precision": 0.980952, "threshold": 0.5}, {"fpr": 0.001111, "recall": 0.865546, "macro_f1": 0.9572, "precision": 0.990385, "threshold": 0.52}, {"fpr": 0.001111, "recall": 0.857143, "macro_f1": 0.954504, "precision": 0.990291, "threshold": 0.54}, {"fpr": 0.001111, "recall": 0.831933, "macro_f1": 0.946282, "precision": 0.99, "threshold": 0.56}, {"fpr": 0.001111, "recall": 0.831933, "macro_f1": 0.946282, "precision": 0.99, "threshold": 0.58}, {"fpr": 0.001111, "recall": 0.831933, "macro_f1": 0.946282, "precision": 0.99, "threshold": 0.6}, {"fpr": 0.001111, "recall": 0.823529, "macro_f1": 0.943497, "precision": 0.989899, "threshold": 0.62}, {"fpr": 0.001111, "recall": 0.815126, "macro_f1": 0.940689, "precision": 0.989796, "threshold": 0.64}, {"fpr": 0.001111, "recall": 0.815126, "macro_f1": 0.940689, "precision": 0.989796, "threshold": 0.66}, {"fpr": 0.001111, "recall": 0.806723, "macro_f1": 0.937858, "precision": 0.989691, "threshold": 0.68}, {"fpr": 0.001111, "recall": 0.806723, "macro_f1": 0.937858, "precision": 0.989691, "threshold": 0.7}, {"fpr": 0.001111, "recall": 0.798319, "macro_f1": 0.935004, "precision": 0.989583, "threshold": 0.72}, {"fpr": 0.001111, "recall": 0.798319, "macro_f1": 0.935004, "precision": 0.989583, "threshold": 0.74}, {"fpr": 0.001111, "recall": 0.798319, "macro_f1": 0.935004, "precision": 0.989583, "threshold": 0.76}, {"fpr": 0.001111, "recall": 0.798319, "macro_f1": 0.935004, "precision": 0.989583, "threshold": 0.78}, {"fpr": 0.001111, "recall": 0.798319, "macro_f1": 0.935004, "precision": 0.989583, "threshold": 0.8}, {"fpr": 0.001111, "recall": 0.789916, "macro_f1": 0.932125, "precision": 0.989474, "threshold": 0.82}, {"fpr": 0.001111, "recall": 0.764706, "macro_f1": 0.923343, "precision": 0.98913, "threshold": 0.84}, {"fpr": 0.001111, "recall": 0.764706, "macro_f1": 0.923343, "precision": 0.98913, "threshold": 0.86}, {"fpr": 0.001111, "recall": 0.764706, "macro_f1": 0.923343, "precision": 0.98913, "threshold": 0.88}, {"fpr": 0.0, "recall": 0.756303, "macro_f1": 0.922694, "precision": 1.0, "threshold": 0.9}, {"fpr": 0.0, "recall": 0.739496, "macro_f1": 0.916655, "precision": 1.0, "threshold": 0.92}, {"fpr": 0.0, "recall": 0.739496, "macro_f1": 0.916655, "precision": 1.0, "threshold": 0.94}, {"fpr": 0.0, "recall": 0.722689, "macro_f1": 0.910511, "precision": 1.0, "threshold": 0.96}, {"fpr": 0.0, "recall": 0.672269, "macro_f1": 0.891406, "precision": 1.0, "threshold": 0.98}], "macro_f1_minus_default_ci95": [-0.02139, 0.008198]}, "svm": {"fpr": 0.003333, "ci95": {"fpr": [0.0, 0.007761], "recall": [0.8, 0.946241], "macro_f1": [0.928968, 0.979687], "precision": [0.92753, 1.0]}, "bands": {"low": {"ham": 883, "spam": 7}, "high": {"ham": 0, "spam": 95}, "uncertain": {"ham": 17, "spam": 17}}, "recall": 0.890756, "accuracy": 0.984298, "macro_f1": 0.960492, "confusion": {"fn": 13, "fp": 3, "tn": 897, "tp": 106}, "precision": 0.972477, "calibration": {"ece": 0.009765, "bins": [{"count": 890, "observed": 0.007865, "predicted": 0.006135}, {"count": 7, "observed": 0.0, "predicted": 0.130152}, {"count": 5, "observed": 0.0, "predicted": 0.240522}, {"count": 5, "observed": 0.6, "predicted": 0.345595}, {"count": 3, "observed": 1.0, "predicted": 0.447127}, {"count": 1, "observed": 1.0, "predicted": 0.541311}, {"count": 1, "observed": 1.0, "predicted": 0.687056}, {"count": 6, "observed": 0.833333, "predicted": 0.74218}, {"count": 6, "observed": 0.666667, "predicted": 0.841795}, {"count": 95, "observed": 1.0, "predicted": 0.989504}], "brier": 0.012127}, "average_cost": 0.102061, "threshold_curve": [{"fpr": 0.078889, "recall": 0.957983, "macro_f1": 0.853085, "precision": 0.616216, "threshold": 0.02}, {"fpr": 0.051111, "recall": 0.94958, "macro_f1": 0.891702, "precision": 0.710692, "threshold": 0.04}, {"fpr": 0.028889, "recall": 0.94958, "macro_f1": 0.928996, "precision": 0.81295, "threshold": 0.06}, {"fpr": 0.022222, "recall": 0.94958, "macro_f1": 0.941134, "precision": 0.849624, "threshold": 0.08}, {"fpr": 0.018889, "recall": 0.941176, "macro_f1": 0.944909, "precision": 0.868217, "threshold": 0.1}, {"fpr": 0.016667, "recall": 0.941176, "macro_f1": 0.949146, "precision": 0.88189, "threshold": 0.12}, {"fpr": 0.013333, "recall": 0.941176, "macro_f1": 0.955613, "precision": 0.903226, "threshold": 0.14}, {"fpr": 0.012222, "recall": 0.941176, "macro_f1": 0.957799, "precision": 0.910569, "threshold": 0.16}, {"fpr": 0.011111, "recall": 0.941176, "macro_f1": 0.96, "precision": 0.918033, "threshold": 0.18}, {"fpr": 0.011111, "recall": 0.941176, "macro_f1": 0.96, "precision": 0.918033, "threshold": 0.2}, {"fpr": 0.01, "recall": 0.941176, "macro_f1": 0.962217, "precision": 0.92562, "threshold": 0.22}, {"fpr": 0.007778, "recall": 0.941176, "macro_f1": 0.966699, "precision": 0.941176, "threshold": 0.24}, {"fpr": 0.006667, "recall": 0.941176, "macro_f1": 0.968965, "precision": 0.949153, "threshold": 0.26}, {"fpr": 0.006667, "recall": 0.941176, "macro_f1": 0.968965, "precision": 0.949153, "threshold": 0.28}, {"fpr": 0.005556, "recall": 0.941176, "macro_f1": 0.971247, "precision": 0.957265, "threshold": 0.3}, {"fpr": 0.004444, "recall": 0.941176, "macro_f1": 0.973545, "precision": 0.965517, "threshold": 0.32}, {"fpr": 0.003333, "recall": 0.932773, "macro_f1": 0.973348, "precision": 0.973684, "threshold": 0.34}, {"fpr": 0.003333, "recall": 0.932773, "macro_f1": 0.973348, "precision": 0.973684, "threshold": 0.36}, {"fpr": 0.003333, "recall": 0.92437, "macro_f1": 0.970816, "precision": 0.973451, "threshold": 0.38}, {"fpr": 0.003333, "recall": 0.915966, "macro_f1": 0.968264, "precision": 0.973214, "threshold": 0.4}, {"fpr": 0.003333, "recall": 0.915966, "macro_f1": 0.968264, "precision": 0.973214, "threshold": 0.42}, {"fpr": 0.003333, "recall": 0.907563, "macro_f1": 0.965694, "precision": 0.972973, "threshold": 0.44}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.46}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.48}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.5}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.52}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.54}, {"fpr": 0.003333, "recall": 0.882353, "macro_f1": 0.957862, "precision": 0.972222, "threshold": 0.56}, {"fpr": 0.003333, "recall": 0.882353, "macro_f1": 0.957862, "precision": 0.972222, "threshold": 0.58}, {"fpr": 0.003333, "recall": 0.882353, "macro_f1": 0.957862, "precision": 0.972222, "threshold": 0.6}, {"fpr": 0.003333, "recall": 0.882353, "macro_f1": 0.957862, "precision": 0.972222, "threshold": 0.62}, {"fpr": 0.003333, "recall": 0.882353, "macro_f1": 0.957862, "precision": 0.972222, "threshold": 0.64}, {"fpr": 0.003333, "recall": 0.882353, "macro_f1": 0.957862, "precision": 0.972222, "threshold": 0.66}, {"fpr": 0.003333, "recall": 0.882353, "macro_f1": 0.957862, "precision": 0.972222, "threshold": 0.68}, {"fpr": 0.003333, "recall": 0.87395, "macro_f1": 0.95521, "precision": 0.971963, "threshold": 0.7}, {"fpr": 0.003333, "recall": 0.865546, "macro_f1": 0.952538, "precision": 0.971698, "threshold": 0.72}, {"fpr": 0.002222, "recall": 0.857143, "macro_f1": 0.952165, "precision": 0.980769, "threshold": 0.74}, {"fpr": 0.002222, "recall": 0.848739, "macro_f1": 0.949448, "precision": 0.980583, "threshold": 0.76}, {"fpr": 0.002222, "recall": 0.831933, "macro_f1": 0.943949, "precision": 0.980198, "threshold": 0.78}, {"fpr": 0.002222, "recall": 0.831933, "macro_f1": 0.943949, "precision": 0.980198, "threshold": 0.8}, {"fpr": 0.001111, "recall": 0.823529, "macro_f1": 0.943497, "precision": 0.989899, "threshold": 0.82}, {"fpr": 0.001111, "recall": 0.815126, "macro_f1": 0.940689, "precision": 0.989796, "threshold": 0.84}, {"fpr": 0.001111, "recall": 0.798319, "macro_f1": 0.935004, "precision": 0.989583, "threshold": 0.86}, {"fpr": 0.001111, "recall": 0.798319, "macro_f1": 0.935004, "precision": 0.989583, "threshold": 0.88}, {"fpr": 0.0, "recall": 0.798319, "macro_f1": 0.937346, "precision": 1.0, "threshold": 0.9}, {"fpr": 0.0, "recall": 0.781513, "macro_f1": 0.93156, "precision": 1.0, "threshold": 0.92}, {"fpr": 0.0, "recall": 0.773109, "macro_f1": 0.92863, "precision": 1.0, "threshold": 0.94}, {"fpr": 0.0, "recall": 0.739496, "macro_f1": 0.916655, "precision": 1.0, "threshold": 0.96}, {"fpr": 0.0, "recall": 0.655462, "macro_f1": 0.884804, "precision": 1.0, "threshold": 0.98}], "macro_f1_minus_default_ci95": [0.0, 0.0]}, "logreg": {"fpr": 0.003333, "ci95": {"fpr": [0.0, 0.007761], "recall": [0.8, 0.946241], "macro_f1": [0.928968, 0.979687], "precision": [0.92753, 1.0]}, "bands": {"low": {"ham": 880, "spam": 7}, "high": {"ham": 0, "spam": 97}, "uncertain": {"ham": 20, "spam": 15}}, "recall": 0.890756, "accuracy": 0.984298, "macro_f1": 0.960492, "confusion": {"fn": 13, "fp": 3, "tn": 897, "tp": 106}, "precision": 0.972477, "calibration": {"ece": 0.007624, "bins": [{"count": 887, "observed": 0.007892, "predicted": 0.006608}, {"count": 11, "observed": 0.0, "predicted": 0.135826}, {"count": 4, "observed": 0.25, "predicted": 0.237129}, {"count": 4, "observed": 0.75, "predicted": 0.35084}, {"count": 4, "observed": 0.5, "predicted": 0.453067}, {"count": 5, "observed": 0.8, "predicted": 0.656215}, {"count": 2, "observed": 1.0, "predicted": 0.733472}, {"count": 5, "observed": 0.6, "predicted": 0.854179}, {"count": 97, "observed": 1.0, "predicted": 0.991987}], "brier": 0.012368}, "average_cost": 0.103042, "threshold_curve": [{"fpr": 0.092222, "recall": 0.957983, "macro_f1": 0.835208, "precision": 0.57868, "threshold": 0.02}, {"fpr": 0.055556, "recall": 0.957983, "macro_f1": 0.887157, "precision": 0.695122, "threshold": 0.04}, {"fpr": 0.038889, "recall": 0.94958, "macro_f1": 0.911646, "precision": 0.763514, "threshold": 0.06}, {"fpr": 0.028889, "recall": 0.94958, "macro_f1": 0.928996, "precision": 0.81295, "threshold": 0.08}, {"fpr": 0.022222, "recall": 0.941176, "macro_f1": 0.938661, "precision": 0.848485, "threshold": 0.1}, {"fpr": 0.018889, "recall": 0.941176, "macro_f1": 0.944909, "precision": 0.868217, "threshold": 0.12}, {"fpr": 0.013333, "recall": 0.941176, "macro_f1": 0.955613, "precision": 0.903226, "threshold": 0.14}, {"fpr": 0.013333, "recall": 0.941176, "macro_f1": 0.955613, "precision": 0.903226, "threshold": 0.16}, {"fpr": 0.01, "recall": 0.941176, "macro_f1": 0.962217, "precision": 0.92562, "threshold": 0.18}, {"fpr": 0.01, "recall": 0.941176, "macro_f1": 0.962217, "precision": 0.92562, "threshold": 0.2}, {"fpr": 0.007778, "recall": 0.941176, "macro_f1": 0.966699, "precision": 0.941176, "threshold": 0.22}, {"fpr": 0.007778, "recall": 0.941176, "macro_f1": 0.966699, "precision": 0.941176, "threshold": 0.24}, {"fpr": 0.006667, "recall": 0.941176, "macro_f1": 0.968965, "precision": 0.949153, "threshold": 0.26}, {"fpr": 0.006667, "recall": 0.941176, "macro_f1": 0.968965, "precision": 0.949153, "threshold": 0.28}, {"fpr": 0.006667, "recall": 0.932773, "macro_f1": 0.966454, "precision": 0.948718, "threshold": 0.3}, {"fpr": 0.006667, "recall": 0.932773, "macro_f1": 0.966454, "precision": 0.948718, "threshold": 0.32}, {"fpr": 0.005556, "recall": 0.92437, "macro_f1": 0.966205, "precision": 0.956522, "threshold": 0.34}, {"fpr": 0.005556, "recall": 0.915966, "macro_f1": 0.963656, "precision": 0.95614, "threshold": 0.36}, {"fpr": 0.005556, "recall": 0.907563, "macro_f1": 0.961088, "precision": 0.955752, "threshold": 0.38}, {"fpr": 0.005556, "recall": 0.907563, "macro_f1": 0.961088, "precision": 0.955752, "threshold": 0.4}, {"fpr": 0.004444, "recall": 0.907563, "macro_f1": 0.963382, "precision": 0.964286, "threshold": 0.42}, {"fpr": 0.004444, "recall": 0.907563, "macro_f1": 0.963382, "precision": 0.964286, "threshold": 0.44}, {"fpr": 0.004444, "recall": 0.89916, "macro_f1": 0.960793, "precision": 0.963964, "threshold": 0.46}, {"fpr": 0.003333, "recall": 0.89916, "macro_f1": 0.963103, "precision": 0.972727, "threshold": 0.48}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.5}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.52}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.54}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.56}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.58}, {"fpr": 0.003333, "recall": 0.890756, "macro_f1": 0.960492, "precision": 0.972477, "threshold": 0.6}, {"fpr": 0.002222, "recall": 0.890756, "macro_f1": 0.962819, "precision": 0.981481, "threshold": 0.62}, {"fpr": 0.002222, "recall": 0.882353, "macro_f1": 0.960187, "precision": 0.981308, "threshold": 0.64}, {"fpr": 0.002222, "recall": 0.87395, "macro_f1": 0.957534, "precision": 0.981132, "threshold": 0.66}, {"fpr": 0.002222, "recall": 0.87395, "macro_f1": 0.957534, "precision": 0.981132, "threshold": 0.68}, {"fpr": 0.002222, "recall": 0.857143, "macro_f1": 0.952165, "precision": 0.980769, "threshold": 0.7}, {"fpr": 0.002222, "recall": 0.848739, "macro_f1": 0.949448, "precision": 0.980583, "threshold": 0.72}, {"fpr": 0.002222, "recall": 0.848739, "macro_f1": 0.949448, "precision": 0.980583, "threshold": 0.74}, {"fpr": 0.002222, "recall": 0.840336, "macro_f1": 0.94671, "precision": 0.980392, "threshold": 0.76}, {"fpr": 0.002222, "recall": 0.840336, "macro_f1": 0.94671, "precision": 0.980392, "threshold": 0.78}, {"fpr": 0.002222, "recall": 0.840336, "macro_f1": 0.94671, "precision": 0.980392, "threshold": 0.8}, {"fpr": 0.002222, "recall": 0.831933, "macro_f1": 0.943949, "precision": 0.980198, "threshold": 0.82}, {"fpr": 0.002222, "recall": 0.823529, "macro_f1": 0.941166, "precision": 0.98, "threshold": 0.84}, {"fpr": 0.002222, "recall": 0.823529, "macro_f1": 0.941166, "precision": 0.98, "threshold": 0.86}, {"fpr": 0.0, "recall": 0.823529, "macro_f1": 0.945847, "precision": 1.0, "threshold": 0.88}, {"fpr": 0.0, "recall": 0.815126, "macro_f1": 0.943037, "precision": 1.0, "threshold": 0.9}, {"fpr": 0.0, "recall": 0.806723, "macro_f1": 0.940203, "precision": 1.0, "threshold": 0.92}, {"fpr": 0.0, "recall": 0.781513, "macro_f1": 0.93156, "precision": 1.0, "threshold": 0.94}, {"fpr": 0.0, "recall": 0.781513, "macro_f1": 0.93156, "precision": 1.0, "threshold": 0.96}, {"fpr": 0.0, "recall": 0.722689, "macro_f1": 0.910511, "precision": 1.0, "threshold": 0.98}], "macro_f1_minus_default_ci95": [0.0, 0.0]}}, "messages": 1019, "always_ham_baseline": {"fpr": 0.0, "recall": 0.0, "accuracy": 0.883219, "macro_f1": 0.468994, "confusion": {"fn": 119, "fp": 0, "tn": 900, "tp": 0}, "precision": 0.0}}, "train": {"spam": 359, "messages": 3058}, "labels": {"nb": "Naive Bayes", "svm": "Linear SVM", "logreg": "Logistic Regression"}, "thresholds": {"low": 0.1, "high": 0.9, "costs": {"false_alarm": 10.0, "missed_spam": 10.0, "manual_review": 1.0}}, "validation": {"spam": 119, "models": {"nb": {"fpr": 0.001111, "ci95": {"fpr": [0.0, 0.00346], "recall": [0.875969, 0.977104], "macro_f1": [0.9607, 0.991999], "precision": [0.967733, 1.0]}, "bands": {"low": {"ham": 879, "spam": 1}, "high": {"ham": 0, "spam": 97}, "uncertain": {"ham": 21, "spam": 21}}, "recall": 0.932773, "accuracy": 0.991168, "macro_f1": 0.978029, "confusion": {"fn": 8, "fp": 1, "tn": 899, "tp": 111}, "precision": 0.991071, "calibration": {"ece": 0.013526, "bins": [{"count": 880, "observed": 0.001136, "predicted": 0.007945}, {"count": 15, "observed": 0.066667, "predicted": 0.14351}, {"count": 9, "observed": 0.444444, "predicted": 0.241402}, {"count": 2, "observed": 0.5, "predicted": 0.380157}, {"count": 1, "observed": 1.0, "predicted": 0.483972}, {"count": 3, "observed": 0.666667, "predicted": 0.593315}, {"count": 4, "observed": 1.0, "predicted": 0.627173}, {"count": 4, "observed": 1.0, "predicted": 0.763264}, {"count": 4, "observed": 1.0, "predicted": 0.846747}, {"count": 97, "observed": 1.0, "predicted": 0.991923}], "brier": 0.00727}, "average_cost": 0.05103, "threshold_curve": [{"fpr": 0.131111, "recall": 1.0, "macro_f1": 0.799192, "precision": 0.50211, "threshold": 0.02}, {"fpr": 0.078889, "recall": 0.991597, "macro_f1": 0.862308, "precision": 0.624339, "threshold": 0.04}, {"fpr": 0.046667, "recall": 0.991597, "macro_f1": 0.910716, "precision": 0.7375, "threshold": 0.06}, {"fpr": 0.033333, "recall": 0.991597, "macro_f1": 0.933195, "precision": 0.797297, "threshold": 0.08}, {"fpr": 0.023333, "recall": 0.991597, "macro_f1": 0.951185, "precision": 0.848921, "threshold": 0.1}, {"fpr": 0.018889, "recall": 0.983193, "macro_f1": 0.957128, "precision": 0.873134, "threshold": 0.12}, {"fpr": 0.015556, "recall": 0.983193, "macro_f1": 0.963526, "precision": 0.89313, "threshold": 0.14}, {"fpr": 0.013333, "recall": 0.983193, "macro_f1": 0.967864, "precision": 0.906977, "threshold": 0.16}, {"fpr": 0.012222, "recall": 0.983193, "macro_f1": 0.970055, "precision": 0.914062, "threshold": 0.18}, {"fpr": 0.007778, "recall": 0.983193, "macro_f1": 0.978975, "precision": 0.943548, "threshold": 0.2}, {"fpr": 0.006667, "recall": 0.97479, "macro_f1": 0.978824, "precision": 0.95082, "threshold": 0.22}, {"fpr": 0.004444, "recall": 0.957983, "macro_f1": 0.978514, "precision": 0.966102, "threshold": 0.24}, {"fpr": 0.004444, "recall": 0.94958, "macro_f1": 0.976039, "precision": 0.965812, "threshold": 0.26}, {"fpr": 0.003333, "recall": 0.94958, "macro_f1": 0.978355, "precision": 0.974138, "threshold": 0.28}, {"fpr": 0.002222, "recall": 0.94958, "macro_f1": 0.980689, "precision": 0.982609, "threshold": 0.3}, {"fpr": 0.002222, "recall": 0.94958, "macro_f1": 0.980689, "precision": 0.982609, "threshold": 0.32}, {"fpr": 0.002222, "recall": 0.94958, "macro_f1": 0.980689, "precision": 0.982609, "threshold": 0.34}, {"fpr": 0.002222, "recall": 0.94958, "macro_f1": 0.980689, "precision": 0.982609, "threshold": 0.36}, {"fpr": 0.002222, "recall": 0.941176, "macro_f1": 0.978194, "precision": 0.982456, "threshold": 0.38}, {"fpr": 0.001111, "recall": 0.941176, "macro_f1": 0.980544, "precision": 0.99115, "threshold": 0.4}, {"fpr": 0.001111, "recall": 0.941176, "macro_f1": 0.980544, "precision": 0.99115, "threshold": 0.42}, {"fpr": 0.001111, "recall": 0.941176, "macro_f1": 0.980544, "precision": 0.99115, "threshold": 0.44}, {"fpr": 0.001111, "recall": 0.941176, "macro_f1": 0.980544, "precision": 0.99115, "threshold": 0.46}, {"fpr": 0.001111, "recall": 0.941176, "macro_f1": 0.980544, "precision": 0.99115, "threshold": 0.48}, {"fpr": 0.001111, "recall": 0.932773, "macro_f1": 0.978029, "precision": 0.991071, "threshold": 0.5}, {"fpr": 0.001111, "recall": 0.932773, "macro_f1": 0.978029, "precision": 0.991071, "threshold": 0.52}, {"fpr": 0.001111, "recall": 0.932773, "macro_f1": 0.978029, "precision": 0.991071, "threshold": 0.54}, {"fpr": 0.001111, "recall": 0.932773, "macro_f1": 0.978029, "precision": 0.991071, "threshold": 0.56}, {"fpr": 0.001111, "recall": 0.932773, "macro_f1": 0.978029, "precision": 0.991071, "threshold": 0.58}, {"fpr": 0.0, "recall": 0.915966, "macro_f1": 0.975308, "precision": 1.0, "threshold": 0.6}, {"fpr": 0.0, "recall": 0.890756, "macro_f1": 0.967526, "precision": 1.0, "threshold": 0.62}, {"fpr": 0.0, "recall": 0.890756, "macro_f1": 0.967526, "precision": 1.0, "threshold": 0.64}, {"fpr": 0.0, "recall": 0.882353, "macro_f1": 0.964891, "precision": 1.0, "threshold": 0.66}, {"fpr": 0.0, "recall": 0.882353, "macro_f1": 0.964891, "precision": 1.0, "threshold": 0.68}, {"fpr": 0.0, "recall": 0.882353, "macro_f1": 0.964891, "precision": 1.0, "threshold": 0.7}, {"fpr": 0.0, "recall": 0.87395, "macro_f1": 0.962235, "precision": 1.0, "threshold": 0.72}, {"fpr": 0.0, "recall": 0.87395, "macro_f1": 0.962235, "precision": 1.0, "threshold": 0.74}, {"fpr": 0.0, "recall": 0.87395, "macro_f1": 0.962235, "precision": 1.0, "threshold": 0.76}, {"fpr": 0.0, "recall": 0.857143, "macro_f1": 0.95686, "precision": 1.0, "threshold": 0.78}, {"fpr": 0.0, "recall": 0.848739, "macro_f1": 0.95414, "precision": 1.0, "threshold": 0.8}, {"fpr": 0.0, "recall": 0.840336, "macro_f1": 0.951398, "precision": 1.0, "threshold": 0.82}, {"fpr": 0.0, "recall": 0.840336, "macro_f1": 0.951398, "precision": 1.0, "threshold": 0.84}, {"fpr": 0.0, "recall": 0.823529, "macro_f1": 0.945847, "precision": 1.0, "threshold": 0.86}, {"fpr": 0.0, "recall": 0.823529, "macro_f1": 0.945847, "precision": 1.0, "threshold": 0.88}, {"fpr": 0.0, "recall": 0.815126, "macro_f1": 0.943037, "precision": 1.0, "threshold": 0.9}, {"fpr": 0.0, "recall": 0.798319, "macro_f1": 0.937346, "precision": 1.0, "threshold": 0.92}, {"fpr": 0.0, "recall": 0.789916, "macro_f1": 0.934465, "precision": 1.0, "threshold": 0.94}, {"fpr": 0.0, "recall": 0.739496, "macro_f1": 0.916655, "precision": 1.0, "threshold": 0.96}, {"fpr": 0.0, "recall": 0.705882, "macro_f1": 0.904256, "precision": 1.0, "threshold": 0.98}], "macro_f1_minus_default_ci95": [-0.01725, 0.014266]}, "svm": {"fpr": 0.001111, "ci95": {"fpr": [0.0, 0.003429], "recall": [0.882979, 0.98361], "macro_f1": [0.962345, 0.993733], "precision": [0.969072, 1.0]}, "bands": {"low": {"ham": 891, "spam": 0}, "high": {"ham": 1, "spam": 104}, "uncertain": {"ham": 8, "spam": 15}}, "recall": 0.941176, "accuracy": 0.992149, "macro_f1": 0.980544, "confusion": {"fn": 7, "fp": 1, "tn": 899, "tp": 112}, "precision": 0.99115, "calibration": {"ece": 0.0111, "bins": [{"count": 891, "observed": 0.0, "predicted": 0.006136}, {"count": 7, "observed": 0.428571, "predicted": 0.121351}, {"count": 2, "observed": 0.5, "predicted": 0.252604}, {"count": 4, "observed": 0.5, "predicted": 0.358657}, {"count": 2, "observed": 0.5, "predicted": 0.445129}, {"count": 3, "observed": 1.0, "predicted": 0.545604}, {"count": 4, "observed": 1.0, "predicted": 0.763976}, {"count": 1, "observed": 1.0, "predicted": 0.85565}, {"count": 105, "observed": 0.990476, "predicted": 0.991159}], "brier": 0.00635}, "average_cost": 0.032385, "threshold_curve": [{"fpr": 0.071111, "recall": 1.0, "macro_f1": 0.875607, "precision": 0.650273, "threshold": 0.02}, {"fpr": 0.04, "recall": 1.0, "macro_f1": 0.924102, "precision": 0.767742, "threshold": 0.04}, {"fpr": 0.02, "recall": 1.0, "macro_f1": 0.959793, "precision": 0.868613, "threshold": 0.06}, {"fpr": 0.014444, "recall": 1.0, "macro_f1": 0.970466, "precision": 0.901515, "threshold": 0.08}, {"fpr": 0.01, "recall": 1.0, "macro_f1": 0.979269, "precision": 0.929688, "threshold": 0.1}, {"fpr": 0.006667, "recall": 0.991597, "macro_f1": 0.983647, "precision": 0.951613, "threshold": 0.12}, {"fpr": 0.006667, "recall": 0.983193, "macro_f1": 0.981244, "precision": 0.95122, "threshold": 0.14}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.16}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.18}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.2}, {"fpr": 0.004444, "recall": 0.97479, "macro_f1": 0.98341, "precision": 0.966667, "threshold": 0.22}, {"fpr": 0.004444, "recall": 0.97479, "macro_f1": 0.98341, "precision": 0.966667, "threshold": 0.24}, {"fpr": 0.004444, "recall": 0.97479, "macro_f1": 0.98341, "precision": 0.966667, "threshold": 0.26}, {"fpr": 0.004444, "recall": 0.97479, "macro_f1": 0.98341, "precision": 0.966667, "threshold": 0.28}, {"fpr": 0.004444, "recall": 0.966387, "macro_f1": 0.980971, "precision": 0.966387, "threshold": 0.3}, {"fpr": 0.004444, "recall": 0.957983, "macro_f1": 0.978514, "precision": 0.966102, "threshold": 0.32}, {"fpr": 0.004444, "recall": 0.957983, "macro_f1": 0.978514, "precision": 0.966102, "threshold": 0.34}, {"fpr": 0.003333, "recall": 0.957983, "macro_f1": 0.980831, "precision": 0.974359, "threshold": 0.36}, {"fpr": 0.003333, "recall": 0.957983, "macro_f1": 0.980831, "precision": 0.974359, "threshold": 0.38}, {"fpr": 0.002222, "recall": 0.94958, "macro_f1": 0.980689, "precision": 0.982609, "threshold": 0.4}, {"fpr": 0.002222, "recall": 0.94958, "macro_f1": 0.980689, "precision": 0.982609, "threshold": 0.42}, {"fpr": 0.001111, "recall": 0.94958, "macro_f1": 0.983039, "precision": 0.991228, "threshold": 0.44}, {"fpr": 0.001111, "recall": 0.94958, "macro_f1": 0.983039, "precision": 0.991228, "threshold": 0.46}, {"fpr": 0.001111, "recall": 0.941176, "macro_f1": 0.980544, "precision": 0.99115, "threshold": 0.48}, {"fpr": 0.001111, "recall": 0.941176, "macro_f1": 0.980544, "precision": 0.99115, "threshold": 0.5}, {"fpr": 0.001111, "recall": 0.932773, "macro_f1": 0.978029, "precision": 0.991071, "threshold": 0.52}, {"fpr": 0.001111, "recall": 0.932773, "macro_f1": 0.978029, "precision": 0.991071, "threshold": 0.54}, {"fpr": 0.001111, "recall": 0.92437, "macro_f1": 0.975495, "precision": 0.990991, "threshold": 0.56}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.58}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.6}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.62}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.64}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.66}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.68}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.7}, {"fpr": 0.001111, "recall": 0.907563, "macro_f1": 0.970369, "precision": 0.990826, "threshold": 0.72}, {"fpr": 0.001111, "recall": 0.907563, "macro_f1": 0.970369, "precision": 0.990826, "threshold": 0.74}, {"fpr": 0.001111, "recall": 0.907563, "macro_f1": 0.970369, "precision": 0.990826, "threshold": 0.76}, {"fpr": 0.001111, "recall": 0.89916, "macro_f1": 0.967776, "precision": 0.990741, "threshold": 0.78}, {"fpr": 0.001111, "recall": 0.882353, "macro_f1": 0.96253, "precision": 0.990566, "threshold": 0.8}, {"fpr": 0.001111, "recall": 0.882353, "macro_f1": 0.96253, "precision": 0.990566, "threshold": 0.82}, {"fpr": 0.001111, "recall": 0.882353, "macro_f1": 0.96253, "precision": 0.990566, "threshold": 0.84}, {"fpr": 0.001111, "recall": 0.87395, "macro_f1": 0.959876, "precision": 0.990476, "threshold": 0.86}, {"fpr": 0.001111, "recall": 0.87395, "macro_f1": 0.959876, "precision": 0.990476, "threshold": 0.88}, {"fpr": 0.001111, "recall": 0.87395, "macro_f1": 0.959876, "precision": 0.990476, "threshold": 0.9}, {"fpr": 0.001111, "recall": 0.865546, "macro_f1": 0.9572, "precision": 0.990385, "threshold": 0.92}, {"fpr": 0.001111, "recall": 0.840336, "macro_f1": 0.949045, "precision": 0.990099, "threshold": 0.94}, {"fpr": 0.001111, "recall": 0.815126, "macro_f1": 0.940689, "precision": 0.989796, "threshold": 0.96}, {"fpr": 0.001111, "recall": 0.756303, "macro_f1": 0.920366, "precision": 0.989011, "threshold": 0.98}], "macro_f1_minus_default_ci95": [-0.012639, 0.01355]}, "logreg": {"fpr": 0.003333, "ci95": {"fpr": [0.0, 0.007769], "recall": [0.908257, 0.983193], "macro_f1": [0.963145, 0.990961], "precision": [0.941176, 1.0]}, "bands": {"low": {"ham": 892, "spam": 1}, "high": {"ham": 1, "spam": 102}, "uncertain": {"ham": 7, "spam": 16}}, "recall": 0.94958, "accuracy": 0.991168, "macro_f1": 0.978355, "confusion": {"fn": 6, "fp": 3, "tn": 897, "tp": 113}, "precision": 0.974138, "calibration": {"ece": 0.009623, "bins": [{"count": 893, "observed": 0.00112, "predicted": 0.00708}, {"count": 5, "observed": 0.4, "predicted": 0.125841}, {"count": 2, "observed": 0.5, "predicted": 0.361482}, {"count": 3, "observed": 0.666667, "predicted": 0.423299}, {"count": 5, "observed": 0.6, "predicted": 0.546436}, {"count": 1, "observed": 1.0, "predicted": 0.645788}, {"count": 2, "observed": 1.0, "predicted": 0.753931}, {"count": 5, "observed": 1.0, "predicted": 0.867954}, {"count": 103, "observed": 0.990291, "predicted": 0.993506}], "brier": 0.006333}, "average_cost": 0.042198, "threshold_curve": [{"fpr": 0.086667, "recall": 1.0, "macro_f1": 0.853934, "precision": 0.604061, "threshold": 0.02}, {"fpr": 0.047778, "recall": 1.0, "macro_f1": 0.911251, "precision": 0.734568, "threshold": 0.04}, {"fpr": 0.03, "recall": 1.0, "macro_f1": 0.941442, "precision": 0.815068, "threshold": 0.06}, {"fpr": 0.015556, "recall": 1.0, "macro_f1": 0.968303, "precision": 0.894737, "threshold": 0.08}, {"fpr": 0.008889, "recall": 0.991597, "macro_f1": 0.979123, "precision": 0.936508, "threshold": 0.1}, {"fpr": 0.006667, "recall": 0.991597, "macro_f1": 0.983647, "precision": 0.951613, "threshold": 0.12}, {"fpr": 0.005556, "recall": 0.983193, "macro_f1": 0.983529, "precision": 0.959016, "threshold": 0.14}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.16}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.18}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.2}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.22}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.24}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.26}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.28}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.3}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.32}, {"fpr": 0.005556, "recall": 0.97479, "macro_f1": 0.981109, "precision": 0.958678, "threshold": 0.34}, {"fpr": 0.004444, "recall": 0.97479, "macro_f1": 0.98341, "precision": 0.966667, "threshold": 0.36}, {"fpr": 0.004444, "recall": 0.966387, "macro_f1": 0.980971, "precision": 0.966387, "threshold": 0.38}, {"fpr": 0.004444, "recall": 0.966387, "macro_f1": 0.980971, "precision": 0.966387, "threshold": 0.4}, {"fpr": 0.004444, "recall": 0.957983, "macro_f1": 0.978514, "precision": 0.966102, "threshold": 0.42}, {"fpr": 0.003333, "recall": 0.94958, "macro_f1": 0.978355, "precision": 0.974138, "threshold": 0.44}, {"fpr": 0.003333, "recall": 0.94958, "macro_f1": 0.978355, "precision": 0.974138, "threshold": 0.46}, {"fpr": 0.003333, "recall": 0.94958, "macro_f1": 0.978355, "precision": 0.974138, "threshold": 0.48}, {"fpr": 0.003333, "recall": 0.94958, "macro_f1": 0.978355, "precision": 0.974138, "threshold": 0.5}, {"fpr": 0.003333, "recall": 0.941176, "macro_f1": 0.975861, "precision": 0.973913, "threshold": 0.52}, {"fpr": 0.002222, "recall": 0.932773, "macro_f1": 0.97568, "precision": 0.982301, "threshold": 0.54}, {"fpr": 0.002222, "recall": 0.932773, "macro_f1": 0.97568, "precision": 0.982301, "threshold": 0.56}, {"fpr": 0.002222, "recall": 0.92437, "macro_f1": 0.973147, "precision": 0.982143, "threshold": 0.58}, {"fpr": 0.001111, "recall": 0.92437, "macro_f1": 0.975495, "precision": 0.990991, "threshold": 0.6}, {"fpr": 0.001111, "recall": 0.92437, "macro_f1": 0.975495, "precision": 0.990991, "threshold": 0.62}, {"fpr": 0.001111, "recall": 0.92437, "macro_f1": 0.975495, "precision": 0.990991, "threshold": 0.64}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.66}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.68}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.7}, {"fpr": 0.001111, "recall": 0.915966, "macro_f1": 0.972942, "precision": 0.990909, "threshold": 0.72}, {"fpr": 0.001111, "recall": 0.907563, "macro_f1": 0.970369, "precision": 0.990826, "threshold": 0.74}, {"fpr": 0.001111, "recall": 0.907563, "macro_f1": 0.970369, "precision": 0.990826, "threshold": 0.76}, {"fpr": 0.001111, "recall": 0.907563, "macro_f1": 0.970369, "precision": 0.990826, "threshold": 0.78}, {"fpr": 0.001111, "recall": 0.89916, "macro_f1": 0.967776, "precision": 0.990741, "threshold": 0.8}, {"fpr": 0.001111, "recall": 0.89916, "macro_f1": 0.967776, "precision": 0.990741, "threshold": 0.82}, {"fpr": 0.001111, "recall": 0.890756, "macro_f1": 0.965163, "precision": 0.990654, "threshold": 0.84}, {"fpr": 0.001111, "recall": 0.882353, "macro_f1": 0.96253, "precision": 0.990566, "threshold": 0.86}, {"fpr": 0.001111, "recall": 0.865546, "macro_f1": 0.9572, "precision": 0.990385, "threshold": 0.88}, {"fpr": 0.001111, "recall": 0.857143, "macro_f1": 0.954504, "precision": 0.990291, "threshold": 0.9}, {"fpr": 0.001111, "recall": 0.857143, "macro_f1": 0.954504, "precision": 0.990291, "threshold": 0.92}, {"fpr": 0.001111, "recall": 0.857143, "macro_f1": 0.954504, "precision": 0.990291, "threshold": 0.94}, {"fpr": 0.0, "recall": 0.815126, "macro_f1": 0.943037, "precision": 1.0, "threshold": 0.96}, {"fpr": 0.0, "recall": 0.781513, "macro_f1": 0.93156, "precision": 1.0, "threshold": 0.98}], "macro_f1_minus_default_ci95": [0.0, 0.0]}}, "messages": 1019, "always_ham_baseline": {"fpr": 0.0, "recall": 0.0, "accuracy": 0.883219, "macro_f1": 0.468994, "confusion": {"fn": 119, "fp": 0, "tn": 900, "tp": 0}, "precision": 0.0}}, "default_model": "logreg", "model_version": "v1", "dataset_version": "uci-sms-v1", "cross_validation": {"nb": {"best": 4, "grid": [{"fpr": 0.003335, "params": {"alpha": 0.003, "fit_prior": true}, "recall": 0.897066, "macro_f1": 0.962256, "precision": 0.972651, "macro_f1_sd": 0.018593}, {"fpr": 0.015195, "params": {"alpha": 0.003, "fit_prior": false}, "recall": 0.92766, "macro_f1": 0.948315, "precision": 0.892731, "macro_f1_sd": 0.015767}, {"fpr": 0.003705, "params": {"alpha": 0.01, "fit_prior": true}, "recall": 0.894249, "macro_f1": 0.960719, "precision": 0.969731, "macro_f1_sd": 0.018178}, {"fpr": 0.017788, "params": {"alpha": 0.01, "fit_prior": false}, "recall": 0.930438, "macro_f1": 0.944104, "precision": 0.875898, "macro_f1_sd": 0.01378}, {"fpr": 0.003335, "params": {"alpha": 0.03, "fit_prior": true}, "recall": 0.897027, "macro_f1": 0.962363, "precision": 0.972808, "macro_f1_sd": 0.014774}, {"fpr": 0.019272, "params": {"alpha": 0.03, "fit_prior": false}, "recall": 0.933216, "macro_f1": 0.942347, "precision": 0.868274, "macro_f1_sd": 0.018557}, {"fpr": 0.002224, "params": {"alpha": 0.1, "fit_prior": true}, "recall": 0.888693, "macro_f1": 0.962014, "precision": 0.981277, "macro_f1_sd": 0.017833}, {"fpr": 0.021866, "params": {"alpha": 0.1, "fit_prior": false}, "recall": 0.941588, "macro_f1": 0.940107, "precision": 0.854927, "macro_f1_sd": 0.020434}, {"fpr": 0.001112, "params": {"alpha": 0.3, "fit_prior": true}, "recall": 0.844053, "macro_f1": 0.949986, "precision": 0.989808, "macro_f1_sd": 0.018828}, {"fpr": 0.017789, "params": {"alpha": 0.3, "fit_prior": false}, "recall": 0.938772, "macro_f1": 0.946858, "precision": 0.878588, "macro_f1_sd": 0.020729}, {"fpr": 0.0, "params": {"alpha": 1.0, "fit_prior": true}, "recall": 0.657433, "macro_f1": 0.885293, "precision": 1.0, "macro_f1_sd": 0.014401}, {"fpr": 0.008893, "params": {"alpha": 1.0, "fit_prior": false}, "recall": 0.877582, "macro_f1": 0.945074, "precision": 0.930537, "macro_f1_sd": 0.024306}]}, "svm": {"best": 3, "grid": [{"fpr": 0.000371, "params": {"C": 0.1, "class_weight": null}, "recall": 0.771792, "macro_f1": 0.926678, "precision": 0.996296, "macro_f1_sd": 0.024785}, {"fpr": 0.008896, "params": {"C": 0.1, "class_weight": "balanced"}, "recall": 0.933177, "macro_f1": 0.962288, "precision": 0.935143, "macro_f1_sd": 0.013252}, {"fpr": 0.002965, "params": {"C": 0.3, "class_weight": null}, "recall": 0.866393, "macro_f1": 0.953239, "precision": 0.975176, "macro_f1_sd": 0.017277}, {"fpr": 0.006302, "params": {"C": 0.3, "class_weight": "balanced"}, "recall": 0.935955, "macro_f1": 0.968266, "precision": 0.953007, "macro_f1_sd": 0.01193}, {"fpr": 0.004078, "params": {"C": 1.0, "class_weight": null}, "recall": 0.896987, "macro_f1": 0.960857, "precision": 0.96781, "macro_f1_sd": 0.01365}, {"fpr": 0.005932, "params": {"C": 1.0, "class_weight": "balanced"}, "recall": 0.930399, "macro_f1": 0.967434, "precision": 0.955818, "macro_f1_sd": 0.016097}, {"fpr": 0.00482, "params": {"C": 3.0, "class_weight": null}, "recall": 0.913693, "macro_f1": 0.964645, "precision": 0.963016, "macro_f1_sd": 0.016301}, {"fpr": 0.005562, "params": {"C": 3.0, "class_weight": "balanced"}, "recall": 0.922066, "macro_f1": 0.965691, "precision": 0.957975, "macro_f1_sd": 0.019286}]}, "logreg": {"best": 7, "grid": [{"fpr": 0.000371, "params": {"C": 1.0, "class_weight": null}, "recall": 0.732746, "macro_f1": 0.91286, "precision": 0.996226, "macro_f1_sd": 0.021875}, {"fpr": 0.010008, "params": {"C": 1.0, "class_weight": "balanced"}, "recall": 0.933177, "macro_f1": 0.960027, "precision": 0.927197, "macro_f1_sd": 0.011439}, {"fpr": 0.001483, "params": {"C": 3.0, "class_weight": null}, "recall": 0.830203, "macro_f1": 0.94428, "precision": 0.987077, "macro_f1_sd": 0.02336}, {"fpr": 0.008896, "params": {"C": 3.0, "class_weight": "balanced"}, "recall": 0.933177, "macro_f1": 0.96222, "precision": 0.934613, "macro_f1_sd": 0.01109}, {"fpr": 0.003336, "params": {"C": 10.0, "class_weight": null}, "recall": 0.874765, "macro_f1": 0.955262, "precision": 0.972451, "macro_f1_sd": 0.015429}, {"fpr": 0.006302, "params": {"C": 10.0, "class_weight": "balanced"}, "recall": 0.930399, "macro_f1": 0.966617, "precision": 0.952685, "macro_f1_sd": 0.012032}, {"fpr": 0.004449, "params": {"C": 30.0, "class_weight": null}, "recall": 0.885876, "macro_f1": 0.956612, "precision": 0.965185, "macro_f1_sd": 0.013569}, {"fpr": 0.00556, "params": {"C": 30.0, "class_weight": "balanced"}, "recall": 0.933177, "macro_f1": 0.968926, "precision": 0.958123, "macro_f1_sd": 0.01077}, {"fpr": 0.004449, "params": {"C": 100.0, "class_weight": null}, "recall": 0.888654, "macro_f1": 0.957498, "precision": 0.964969, "macro_f1_sd": 0.010767}, {"fpr": 0.005561, "params": {"C": 100.0, "class_weight": "balanced"}, "recall": 0.927621, "macro_f1": 0.967322, "precision": 0.958155, "macro_f1_sd": 0.013683}, {"fpr": 0.005189, "params": {"C": 300.0, "class_weight": null}, "recall": 0.896987, "macro_f1": 0.958497, "precision": 0.959149, "macro_f1_sd": 0.013061}, {"fpr": 0.007414, "params": {"C": 300.0, "class_weight": "balanced"}, "recall": 0.922066, "macro_f1": 0.961943, "precision": 0.945063, "macro_f1_sd": 0.016131}]}}}, "studies": {"model": "Logistic Regression", "seeds": 10, "params": {"C": 30.0, "class_weight": "balanced"}, "studies": {"split": {"random": {"fpr": {"sd": 0.000546, "mean": 0.003212}, "recall": {"sd": 0.00246, "mean": 0.952343}, "macro_f1": {"sd": 0.001387, "mean": 0.980024}, "precision": {"sd": 0.003561, "mean": 0.978686}}, "by_cluster": {"fpr": {"sd": 0.00049, "mean": 0.00485}, "recall": {"sd": 0.003387, "mean": 0.948862}, "macro_f1": {"sd": 0.001015, "mean": 0.975991}, "precision": {"sd": 0.003081, "mean": 0.968054}}}, "features": {"words": {"fpr": {"sd": 0.001321, "mean": 0.006076}, "recall": {"sd": 0.004558, "mean": 0.923955}, "macro_f1": {"sd": 0.002454, "mean": 0.965067}, "precision": {"sd": 0.009629, "mean": 0.952992}}, "words_and_characters": {"fpr": {"sd": 0.001051, "mean": 0.00578}, "recall": {"sd": 0.006973, "mean": 0.925905}, "macro_f1": {"sd": 0.001936, "mean": 0.966255}, "precision": {"sd": 0.007596, "mean": 0.955256}}}, "threshold": {"0.5": {"fpr": {"sd": 0.000582, "mean": 0.004934}, "recall": {"sd": 0.005297, "mean": 0.934673}, "macro_f1": {"sd": 0.002326, "mean": 0.970611}, "precision": {"sd": 0.004434, "mean": 0.961746}}, "0.6": {"fpr": {"sd": 0.000722, "mean": 0.004645}, "recall": {"sd": 0.003872, "mean": 0.937521}, "macro_f1": {"sd": 0.00206, "mean": 0.972062}, "precision": {"sd": 0.00543, "mean": 0.964026}}, "0.7": {"fpr": {"sd": 0.000699, "mean": 0.004468}, "recall": {"sd": 0.002786, "mean": 0.934841}, "macro_f1": {"sd": 0.00176, "mean": 0.971628}, "precision": {"sd": 0.005261, "mean": 0.965261}}}}}}');


--
-- Data for Name: ruleset_revisions; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.ruleset_revisions (id, version, settings, note, created_by, created_at) VALUES
	(1, 'v2', '{}', 'Rules that come with the system', NULL, '2027-01-02 10:38:12.510094+00');


--
-- Data for Name: run_items; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.run_items (run_id, "position", at_seconds, msg_id, language, level, score, warned, points, signs, recommendation) VALUES
	(1, 1, 380, 'UCI-3127', 'en', 'high', 99, false, 0, '{}', 'caution'),
	(1, 2, 408, 'UCI-1441', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 3, 546, 'UCI-1571', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 4, 600, 'UCI-2835', 'en', 'high', 99, true, 3, '{prize}', 'caution_verify'),
	(1, 5, 650, 'UCI-3511', 'en', 'low', 2, false, 0, '{}', 'no_action'),
	(1, 6, 934, 'UCI-4504', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 7, 1418, 'UCI-0888', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 8, 1491, 'UCI-5454', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 9, 1605, 'UCI-4162', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 10, 1621, 'UCI-4450', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 11, 1652, 'UCI-0819', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 12, 1964, 'UCI-2963', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 13, 2042, 'UCI-3805', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 14, 2112, 'UCI-0499', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 15, 2236, 'UCI-1841', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 16, 2242, 'UCI-0670', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 17, 2321, 'UCI-4119', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 18, 2383, 'UCI-0154', 'en', 'uncertain', 54, false, 0, '{}', 'review'),
	(1, 19, 2556, 'UCI-0297', 'en', 'high', 99, false, 0, '{}', 'caution'),
	(1, 20, 2571, 'UCI-4361', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 21, 2863, 'UCI-1680', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 22, 2870, 'UCI-4011', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 23, 2889, 'UCI-1475', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 24, 2970, 'UCI-0451', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 25, 3071, 'UCI-3202', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 26, 3095, 'UCI-3357', 'en', 'low', 5, false, 0, '{}', 'no_action'),
	(1, 27, 3107, 'UCI-1008', 'en', 'high', 99, false, 0, '{}', 'caution'),
	(1, 28, 3306, 'UCI-3949', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 29, 3331, 'UCI-2051', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 30, 3412, 'UCI-2221', 'en', 'high', 99, true, 4, '{prize,impersonation}', 'caution_verify'),
	(1, 31, 3499, 'UCI-0869', 'en', 'high', 99, false, 0, '{}', 'caution'),
	(1, 32, 3548, 'UCI-5049', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 33, 3627, 'UCI-0635', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 34, 3694, 'UCI-3812', 'en', 'low', 2, false, 0, '{}', 'no_action'),
	(1, 35, 3939, 'UCI-2663', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 36, 3960, 'UCI-1366', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 37, 4073, 'UCI-4638', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 38, 4098, 'UCI-2485', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 39, 4143, 'UCI-0906', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 40, 4243, 'UCI-4617', 'en', 'high', 98, false, 0, '{}', 'caution'),
	(1, 41, 4276, 'UCI-4649', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 42, 4310, 'UCI-2269', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 43, 4435, 'UCI-2144', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 44, 4442, 'UCI-1281', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 45, 4497, 'UCI-4221', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 46, 5080, 'UCI-1443', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 47, 5579, 'UCI-0722', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 48, 5586, 'UCI-0798', 'en', 'high', 99, false, 0, '{}', 'caution'),
	(1, 49, 5607, 'UCI-0228', 'en', 'uncertain', 65, false, 0, '{}', 'review'),
	(1, 50, 5635, 'UCI-3406', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 51, 5879, 'UCI-1671', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 52, 6070, 'UCI-3370', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 53, 6260, 'UCI-0462', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 54, 6302, 'UCI-3744', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 55, 6317, 'UCI-0284', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 56, 6479, 'UCI-1019', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 57, 6588, 'UCI-2319', 'unknown', 'insufficient', NULL, false, 0, '{}', 'review'),
	(1, 58, 6673, 'UCI-0588', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 59, 7066, 'UCI-3128', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 60, 7161, 'UCI-4750', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 61, 7162, 'UCI-3565', 'en', 'high', 99, false, 0, '{}', 'caution'),
	(1, 62, 7315, 'UCI-1677', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 63, 7347, 'UCI-1047', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 64, 7445, 'UCI-5040', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 65, 7697, 'UCI-1365', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 66, 7710, 'UCI-3911', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 67, 7721, 'UCI-1684', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 68, 7731, 'UCI-1384', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 69, 7803, 'UCI-2401', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 70, 7832, 'UCI-5400', 'unknown', 'insufficient', NULL, false, 0, '{}', 'review'),
	(1, 71, 7915, 'UCI-1556', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 72, 8029, 'UCI-3534', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 73, 8050, 'UCI-4037', 'en', 'high', 99, true, 3, '{prize}', 'caution_verify'),
	(1, 74, 8140, 'UCI-0894', 'unknown', 'insufficient', NULL, false, 0, '{}', 'review'),
	(1, 75, 8168, 'UCI-5442', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 76, 8228, 'UCI-5464', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 77, 8440, 'UCI-0380', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 78, 8609, 'UCI-0587', 'en', 'low', 3, false, 0, '{}', 'no_action'),
	(1, 79, 8617, 'UCI-4211', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 80, 8667, 'UCI-4788', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 81, 8696, 'UCI-2426', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 82, 8697, 'UCI-2493', 'en', 'insufficient', NULL, false, 0, '{}', 'review'),
	(1, 83, 8829, 'UCI-1750', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 84, 8920, 'UCI-0121', 'en', 'high', 99, false, 0, '{}', 'caution'),
	(1, 85, 8948, 'UCI-2930', 'en', 'insufficient', NULL, false, 0, '{}', 'review'),
	(1, 86, 9069, 'UCI-3859', 'en', 'low', 2, false, 0, '{}', 'no_action'),
	(1, 87, 9142, 'UCI-4506', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 88, 9192, 'UCI-2396', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 89, 9193, 'UCI-3938', 'en', 'low', 2, false, 0, '{}', 'no_action'),
	(1, 90, 9200, 'UCI-1040', 'en', 'low', 2, false, 0, '{}', 'no_action'),
	(1, 91, 9393, 'UCI-2185', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 92, 9604, 'UCI-1996', 'en', 'low', 4, false, 0, '{}', 'no_action'),
	(1, 93, 9675, 'UCI-5531', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 94, 9837, 'UCI-4381', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 95, 9915, 'UCI-1355', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 96, 9930, 'UCI-0198', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 97, 9942, 'UCI-5083', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 98, 9975, 'UCI-1240', 'en', 'low', 2, false, 0, '{}', 'no_action'),
	(1, 99, 10182, 'UCI-3664', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 100, 10325, 'UCI-5041', 'en', 'low', 1, false, 0, '{}', 'no_action');
INSERT INTO public.run_items (run_id, "position", at_seconds, msg_id, language, level, score, warned, points, signs, recommendation) VALUES
	(1, 101, 10502, 'UCI-0501', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 102, 10708, 'UCI-5243', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 103, 10730, 'UCI-0030', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 104, 10755, 'UCI-3516', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 105, 10765, 'UCI-4399', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 106, 10901, 'UCI-2391', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 107, 11095, 'UCI-2287', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 108, 11142, 'UCI-1399', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 109, 11230, 'UCI-0790', 'en', 'high', 99, false, 0, '{}', 'caution'),
	(1, 110, 11245, 'UCI-3346', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 111, 11484, 'UCI-0979', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 112, 11664, 'UCI-1100', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 113, 12000, 'UCI-0274', 'en', 'high', 99, false, 2, '{link}', 'caution'),
	(1, 114, 12150, 'UCI-1716', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 115, 12342, 'UCI-3482', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 116, 12344, 'UCI-4007', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 117, 12464, 'UCI-2502', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 118, 12501, 'UCI-5203', 'en', 'high', 94, false, 2, '{link}', 'caution'),
	(1, 119, 12741, 'UCI-0300', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 120, 12887, 'UCI-3147', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 121, 13067, 'UCI-4453', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 122, 13216, 'UCI-0386', 'en', 'high', 99, false, 0, '{}', 'caution'),
	(1, 123, 13244, 'UCI-3704', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 124, 13384, 'UCI-0418', 'en', 'low', 9, false, 0, '{}', 'no_action'),
	(1, 125, 13394, 'UCI-2392', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 126, 13579, 'UCI-4253', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 127, 13755, 'UCI-4888', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 128, 13778, 'UCI-4216', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 129, 13930, 'UCI-0302', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 130, 13986, 'UCI-1379', 'en', 'high', 97, false, 0, '{}', 'caution'),
	(1, 131, 14019, 'UCI-4066', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 132, 14161, 'UCI-2885', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 133, 14185, 'UCI-4951', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 134, 14187, 'UCI-0999', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 135, 14206, 'UCI-3824', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 136, 14242, 'UCI-2166', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 137, 14422, 'UCI-5358', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 138, 14729, 'UCI-2693', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 139, 14758, 'UCI-1812', 'en', 'low', 8, false, 0, '{}', 'no_action'),
	(1, 140, 14850, 'UCI-2625', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 141, 14896, 'UCI-2922', 'en', 'low', 2, false, 0, '{}', 'no_action'),
	(1, 142, 15254, 'UCI-0676', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 143, 15323, 'UCI-3966', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 144, 15575, 'UCI-2282', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 145, 15586, 'UCI-3894', 'en', 'high', 99, true, 4, '{prize,urgency}', 'caution_verify'),
	(1, 146, 15903, 'UCI-2001', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 147, 15920, 'UCI-5510', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 148, 16216, 'UCI-4827', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 149, 16244, 'UCI-4855', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 150, 16254, 'UCI-1403', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 151, 16305, 'UCI-2239', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 152, 16423, 'UCI-3618', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 153, 16457, 'UCI-1669', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 154, 16540, 'UCI-2863', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 155, 16605, 'UCI-0094', 'en', 'high', 99, true, 4, '{prize,impersonation}', 'caution_verify'),
	(1, 156, 16649, 'UCI-3658', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 157, 16726, 'UCI-5224', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 158, 16753, 'UCI-5551', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 159, 16864, 'UCI-0441', 'en', 'low', 1, false, 0, '{}', 'no_action'),
	(1, 160, 16864, 'UCI-3903', 'en', 'low', 1, false, 0, '{}', 'no_action');


--
-- Data for Name: runs; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.runs (id, owner_id, parent_id, created_at, seed, size, spam_rate, model, low, high, cost_missed_spam, cost_false_alarm, cost_manual_review, model_version, ruleset_version, summary, fingerprint, duration_ms, note) VALUES
	(1, NULL, NULL, '2027-01-02 10:38:12.510094+00', 42, 160, 0.12, 'logreg', 0.1, 0.9, 10, 10, 1, 'v1', 'v2', '{"ham": 141, "cost": 7, "spam": 19, "levels": {"low": 135, "high": 18, "uncertain": 2, "insufficient": 5}, "messages": 160, "missed_spam": 0, "spam_caught": 18, "false_alarms": 0, "needs_review": 7, "spam_signals": 18, "scam_warnings": 5, "cost_per_message": 0.04375, "false_alarm_rate": 0.0}', 'f413b6876e6a3612', 0.53, 'Demo run that comes with the system');


--
-- Data for Name: samples; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.samples (id, title, text, source, scenario, msg_id, label, translation) VALUES
	('S01', 'Everyday English message', 'Thanks. It was only from tescos but quite nice. All gone now. Speak soon', 'uci_test', 'A', 'UCI-1967', 'ham', NULL),
	('S02', 'English prize spam', 'URGENT! Your mobile was awarded a £1,500 Bonus Caller Prize on [NUMBER]. Our final attempt 2 contact U! Call [PHONE]', 'uci_test', 'B1', 'UCI-2955', 'spam', NULL),
	('S03', 'Too short to judge', 'Yes fine', 'uci_test', 'B2', 'UCI-4701', 'ham', NULL),
	('S04', 'Fake bank asking for an OTP, in Vietnamese', 'Ngân hàng ABC thông báo: tài khoản của quý khách sẽ bị khóa trong 24h. Vui lòng gửi mã OTP về số 0900 000 000 hoặc xác minh tại http://abc.example.com', 'made_up', 'B3', NULL, NULL, 'ABC Bank: your account will be locked within 24 hours. Please send the OTP to 0900 000 000 or verify at http://abc.example.com'),
	('S05', 'Spam without any scam sign', 'You have 1 new voicemail. Please call [PHONE]', 'uci_test', NULL, 'UCI-1197', 'spam', NULL),
	('S06', 'A miss: labelled spam, but the model scores it low', 'LIFE has never been this much fun and great until you came in. You made it truly special for me. I won''t forget you! enjoy @ one gbp/sms', 'uci_test', NULL, 'UCI-3420', 'spam', NULL),
	('S07', 'The model is not sure about this spam', 'Missed call alert. These numbers called but left no message. [PHONE]', 'uci_test', NULL, 'UCI-4214', 'spam', NULL),
	('S08', 'A normal message that looks like an ad', 'Hey...Great deal...Farm tour 9am to 5pm $95/pax, $50 deposit by 16 May', 'uci_test', NULL, 'UCI-1291', 'ham', NULL),
	('S09', 'A language the model does not know', 'Ultimately tor motive tui achieve korli.', 'uci_test', NULL, 'UCI-2571', 'ham', NULL),
	('S10', 'Fake bank asking for a code, in English', 'Your bank account has been suspended. Reply with the verification code we just sent you to unlock it.', 'made_up', NULL, NULL, NULL, NULL),
	('S11', 'Genuine OTP notice, in English', 'Your verification code is 482913. Never share this code with anyone.', 'made_up', NULL, NULL, NULL, NULL),
	('S12', 'Genuine OTP notice, in Vietnamese', 'Mã OTP của quý khách là 123456, có hiệu lực trong 5 phút. Tuyệt đối không chia sẻ mã OTP cho bất kỳ ai.', 'made_up', NULL, NULL, NULL, 'Your OTP is 123456, valid for 5 minutes. Never share the OTP with anyone.'),
	('S13', 'Child with a new phone number, in Vietnamese', 'Mẹ ơi con làm hỏng điện thoại, đây là số mới của con. Mẹ chuyển giúp con 3 triệu vào STK 0000000000 gấp nhé', 'made_up', NULL, NULL, NULL, 'Mum, I broke my phone, this is my new number. Please transfer 3 million to account 0000000000 urgently'),
	('S14', 'Prize that needs a fee, typed without accents', 'Chuc mung ban da trung thuong xe may. Nop phi ho so 500.000d de nhan giai', 'made_up', NULL, NULL, NULL, 'Congratulations, you won a motorbike. Pay a 500,000 VND processing fee to receive it'),
	('S15', 'Easy job with high pay, in Vietnamese', 'Tuyển cộng tác viên làm tại nhà, việc nhẹ lương cao, thu nhập 500k mỗi ngày', 'made_up', NULL, NULL, NULL, 'Hiring collaborators to work from home, easy job with high pay, earn 500k a day'),
	('S16', 'Fake police threat, in Vietnamese', 'Công an thông báo: bạn liên quan đường dây rửa tiền, đã có lệnh bắt. Chuyển 20.000.000đ vào STK 0000000000 để phục vụ điều tra', 'made_up', NULL, NULL, NULL, 'Police notice: you are linked to a money laundering ring and there is an arrest warrant. Transfer 20,000,000 VND to account 0000000000 for the investigation');


--
-- Data for Name: sessions; Type: TABLE DATA; Schema: public; Owner: -
--



--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.users (id, username, name, role, password_hash, active, created_at) VALUES
	(1, 'viewer', 'Demo Viewer', 'viewer', 'not set', true, '2027-01-02 10:38:12.510094+00'),
	(2, 'analyst', 'Demo Analyst', 'analyst', 'not set', true, '2027-01-02 10:38:12.510094+00'),
	(3, 'admin', 'Demo Admin', 'admin', 'not set', true, '2027-01-02 10:38:12.510094+00');


--
-- Name: audit_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.audit_log_id_seq', 1, false);


--
-- Name: cases_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.cases_id_seq', 1, false);


--
-- Name: ruleset_revisions_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.ruleset_revisions_id_seq', 1, true);


--
-- Name: runs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.runs_id_seq', 1, true);


--
-- Name: users_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.users_id_seq', 3, true);


--
-- Name: alembic_version alembic_version_pkc; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.alembic_version
    ADD CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num);


--
-- Name: audit_log pk_audit_log; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT pk_audit_log PRIMARY KEY (id);


--
-- Name: cases pk_cases; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases
    ADD CONSTRAINT pk_cases PRIMARY KEY (id);


--
-- Name: dataset_versions pk_dataset_versions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.dataset_versions
    ADD CONSTRAINT pk_dataset_versions PRIMARY KEY (version);


--
-- Name: messages pk_messages; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT pk_messages PRIMARY KEY (id);


--
-- Name: model_versions pk_model_versions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.model_versions
    ADD CONSTRAINT pk_model_versions PRIMARY KEY (version);


--
-- Name: ruleset_revisions pk_ruleset_revisions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ruleset_revisions
    ADD CONSTRAINT pk_ruleset_revisions PRIMARY KEY (id);


--
-- Name: run_items pk_run_items; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.run_items
    ADD CONSTRAINT pk_run_items PRIMARY KEY (run_id, "position");


--
-- Name: runs pk_runs; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.runs
    ADD CONSTRAINT pk_runs PRIMARY KEY (id);


--
-- Name: samples pk_samples; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.samples
    ADD CONSTRAINT pk_samples PRIMARY KEY (id);


--
-- Name: sessions pk_sessions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT pk_sessions PRIMARY KEY (id);


--
-- Name: users pk_users; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT pk_users PRIMARY KEY (id);


--
-- Name: ruleset_revisions uq_ruleset_revisions_version; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ruleset_revisions
    ADD CONSTRAINT uq_ruleset_revisions_version UNIQUE (version);


--
-- Name: users uq_users_username; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT uq_users_username UNIQUE (username);


--
-- Name: ix_audit_log_action; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_audit_log_action ON public.audit_log USING btree (action);


--
-- Name: ix_audit_log_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_audit_log_at ON public.audit_log USING btree (at);


--
-- Name: ix_cases_owner_id_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_cases_owner_id_id ON public.cases USING btree (owner_id, id);


--
-- Name: ix_runs_fingerprint; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_runs_fingerprint ON public.runs USING btree (fingerprint);


--
-- Name: ix_runs_owner_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_runs_owner_id ON public.runs USING btree (owner_id);


--
-- Name: ix_sessions_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_sessions_user_id ON public.sessions USING btree (user_id);


--
-- Name: audit_log fk_audit_log_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT fk_audit_log_user_id FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: cases fk_cases_model_version; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases
    ADD CONSTRAINT fk_cases_model_version FOREIGN KEY (model_version) REFERENCES public.model_versions(version);


--
-- Name: cases fk_cases_owner_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases
    ADD CONSTRAINT fk_cases_owner_id FOREIGN KEY (owner_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: cases fk_cases_ruleset_version; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases
    ADD CONSTRAINT fk_cases_ruleset_version FOREIGN KEY (ruleset_version) REFERENCES public.ruleset_revisions(version);


--
-- Name: cases fk_cases_run_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases
    ADD CONSTRAINT fk_cases_run_id FOREIGN KEY (run_id) REFERENCES public.runs(id) ON DELETE SET NULL;


--
-- Name: cases fk_cases_sample_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cases
    ADD CONSTRAINT fk_cases_sample_id FOREIGN KEY (sample_id) REFERENCES public.samples(id) ON DELETE SET NULL;


--
-- Name: messages fk_messages_dataset_version; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.messages
    ADD CONSTRAINT fk_messages_dataset_version FOREIGN KEY (dataset_version) REFERENCES public.dataset_versions(version);


--
-- Name: model_versions fk_model_versions_dataset_version; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.model_versions
    ADD CONSTRAINT fk_model_versions_dataset_version FOREIGN KEY (dataset_version) REFERENCES public.dataset_versions(version);


--
-- Name: ruleset_revisions fk_ruleset_revisions_created_by; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ruleset_revisions
    ADD CONSTRAINT fk_ruleset_revisions_created_by FOREIGN KEY (created_by) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: run_items fk_run_items_msg_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.run_items
    ADD CONSTRAINT fk_run_items_msg_id FOREIGN KEY (msg_id) REFERENCES public.messages(id);


--
-- Name: run_items fk_run_items_run_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.run_items
    ADD CONSTRAINT fk_run_items_run_id FOREIGN KEY (run_id) REFERENCES public.runs(id) ON DELETE CASCADE;


--
-- Name: runs fk_runs_model_version; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.runs
    ADD CONSTRAINT fk_runs_model_version FOREIGN KEY (model_version) REFERENCES public.model_versions(version);


--
-- Name: runs fk_runs_owner_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.runs
    ADD CONSTRAINT fk_runs_owner_id FOREIGN KEY (owner_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: runs fk_runs_parent_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.runs
    ADD CONSTRAINT fk_runs_parent_id FOREIGN KEY (parent_id) REFERENCES public.runs(id) ON DELETE SET NULL;


--
-- Name: runs fk_runs_ruleset_version; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.runs
    ADD CONSTRAINT fk_runs_ruleset_version FOREIGN KEY (ruleset_version) REFERENCES public.ruleset_revisions(version);


--
-- Name: sessions fk_sessions_user_id; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT fk_sessions_user_id FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--


