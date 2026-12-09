import { api } from "@convex/_generated/api";
import type { Doc } from "@convex/_generated/dataModel";
import { KIND_LABELS, LIMITS } from "@convex/shared/constants";
import { Link } from "@tanstack/react-router";
import { useMutation } from "convex/react";
import { useEffect, useRef, useState } from "react";
import { Art } from "@/components/art";
import { Markdown } from "@/components/markdown";
import { errorMessage, timeAgo } from "@/lib/utils";

type Item = Doc<"items"> & { record: Doc<"records"> };

const dateFormat = new Intl.DateTimeFormat("en", { dateStyle: "medium" });

/**
 * One item of a list up close: big art, the note in full and when it was added. Opened from
 * layouts that leave the note out (the grids). The list's owner can also write the note and
 * remove the item from here. Same modal and backdrop as AddItemDialog.
 */
export function ItemDialog({
	item,
	rank,
	isOwner,
	onClose,
}: {
	item: Item | null;
	rank?: number;
	isOwner: boolean;
	onClose: () => void;
}) {
	const ref = useRef<HTMLDialogElement>(null);
	const open = item !== null;
	// Set while a note has unsaved changes, so a stray backdrop click or Escape asks first.
	const dirty = useRef(false);

	useEffect(() => {
		const dialog = ref.current;
		if (!dialog) return;
		if (open && !dialog.open) dialog.showModal();
		if (!open && dialog.open) dialog.close();
	}, [open]);

	const dismiss = () => {
		if (dirty.current && !confirm("Discard your note?")) return;
		dirty.current = false;
		onClose();
	};

	return (
		<dialog
			ref={ref}
			aria-label={item?.record.title ?? "Item"}
			onCancel={(e) => {
				e.preventDefault();
				dismiss();
			}}
			onClose={onClose}
			className="add-dialog fixed inset-0 m-0 size-full max-h-none max-w-none overflow-y-auto bg-transparent p-0 text-ink"
		>
			<div aria-hidden className="add-backdrop fixed inset-0" onClick={dismiss}>
				<div className="add-backdrop-dots absolute inset-0" />
			</div>
			{item && (
				<Details
					key={item._id}
					item={item}
					rank={rank}
					isOwner={isOwner}
					onDirty={(d) => {
						dirty.current = d;
					}}
					onClose={dismiss}
					onRemoved={() => {
						dirty.current = false;
						onClose();
					}}
				/>
			)}
		</dialog>
	);
}

function Details({
	item,
	rank,
	isOwner,
	onDirty,
	onClose,
	onRemoved,
}: {
	item: Item;
	rank?: number;
	isOwner: boolean;
	onDirty: (dirty: boolean) => void;
	onClose: () => void;
	onRemoved: () => void;
}) {
	const { record } = item;
	const title = record.subtitle && record.kind === "book" ? `${record.title}: ${record.subtitle}` : record.title;
	const meta = [KIND_LABELS[record.kind].one, record.year, record.creators.join(", ")].filter(Boolean);
	const remove = useMutation(api.items.remove);
	// The note being written; null when it isn't.
	const [draft, setDraft] = useState<string | null>(null);

	useEffect(() => {
		onDirty(draft !== null && draft !== (item.note ?? ""));
	}, [draft, item.note, onDirty]);

	return (
		<div className="add-panel halftone relative isolate mx-auto mt-5 mb-10 sm:mt-[12vh]">
			<div className="border border-[color-mix(in_oklab,var(--ink)_30%,var(--paper))] bg-paper p-5 sm:p-7">
				<div className="flex flex-col gap-5 sm:flex-row sm:gap-7">
					<Art image={record.image} kind={record.kind} alt="" sizes="200px" priority className="w-32 shrink-0 self-start sm:w-50" />
					<div className="min-w-0 flex-1">
						<div className="flex items-start gap-3">
							{rank !== undefined && (
								<span
									className="grid min-w-9 shrink-0 place-items-center border border-edge bg-paper px-1 text-[15px] leading-9 tabular-nums"
									aria-label={`Number ${rank}`}
								>
									{rank}
								</span>
							)}
							<h2 className="min-w-0 flex-1 font-serif text-[clamp(1.7rem,4vw,2.3rem)] leading-[1.05] tracking-tight [overflow-wrap:anywhere]">
								{title}
							</h2>
							<button type="button" className="btn btn-icon shrink-0" onClick={onClose} aria-label="Close" title="Close">
								✕
							</button>
						</div>
						<p className="mt-1.5 text-[12px] text-muted">{meta.join(" · ")}</p>
						<p className="mt-1 text-[12px]">
							<Link
								to="/$kind/$id"
								params={{ kind: record.kind, id: record.sourceId }}
								search={record.language ? { lang: record.language } : {}}
							>
								More about this {KIND_LABELS[record.kind].one} →
							</Link>
						</p>

						<dl className="mt-5 grid grid-cols-[auto_1fr] items-baseline gap-x-4 gap-y-3 border-t border-rule pt-4 text-[13px]">
							<dt className="label">Added</dt>
							<dd>
								{dateFormat.format(item._creationTime)}{" "}
								<span className="text-muted">· {timeAgo(item._creationTime)}</span>
							</dd>
							<dt className="label">Note</dt>
							<dd className="min-w-0">
								{draft !== null ? (
									<NoteForm item={item} draft={draft} setDraft={setDraft} />
								) : item.note ? (
									<>
										<Markdown text={item.note} className="prose-note text-[14px] leading-relaxed" />
										{isOwner && (
											<button type="button" className="linkish mt-2 text-[12px]" onClick={() => setDraft(item.note ?? "")}>
												edit note
											</button>
										)}
									</>
								) : isOwner ? (
									<button type="button" className="linkish" onClick={() => setDraft("")}>
										+ add a note
									</button>
								) : (
									<span className="text-muted italic opacity-70">No note added</span>
								)}
							</dd>
						</dl>

						{isOwner && (
							<div className="mt-6 flex justify-end border-t border-rule pt-4">
								<button
									type="button"
									className="btn btn-danger"
									onClick={() => {
										if (!confirm(`Remove “${record.title}” from this list?`)) return;
										// Close first: the grid finds the open item by index, so it would slide to the next one.
										onRemoved();
										remove({ itemId: item._id }).catch((err) => alert(errorMessage(err)));
									}}
								>
									Remove from list
								</button>
							</div>
						)}
					</div>
				</div>
			</div>
		</div>
	);
}

function NoteForm({ item, draft, setDraft }: { item: Item; draft: string; setDraft: (d: string | null) => void }) {
	const setNote = useMutation(api.items.setNote);
	const [busy, setBusy] = useState(false);

	return (
		<form
			onSubmit={async (e) => {
				e.preventDefault();
				setBusy(true);
				try {
					await setNote({ itemId: item._id, note: draft });
					setDraft(null);
				} catch (err) {
					alert(errorMessage(err));
				} finally {
					setBusy(false);
				}
			}}
		>
			<textarea
				autoFocus
				className="field text-[14px] leading-relaxed pointer-coarse:text-[16px]"
				rows={8}
				maxLength={LIMITS.itemNote}
				value={draft}
				onChange={(e) => setDraft(e.target.value)}
				placeholder="A note about this one…"
			/>
			<p className="mt-1 text-[11px] text-muted">
				Markdown works. Leave it empty for no note. {draft.length}/{LIMITS.itemNote}
			</p>
			<div className="mt-2 flex gap-2">
				<button type="submit" className="btn btn-primary" disabled={busy || draft === (item.note ?? "")}>
					{busy ? "saving…" : "save note"}
				</button>
				<button type="button" className="btn" disabled={busy} onClick={() => setDraft(null)}>
					cancel
				</button>
			</div>
		</form>
	);
}
