#!/usr/bin/env python3
"""
Document Generation Helpers for ESN File Shares

Generates realistic Office documents with proper formatting and metadata.
Used by Claude Code when generating file share content.

Usage:
    from docgen import create_docx, create_xlsx, create_pptx, create_pdf, create_email_txt
"""

import os
import subprocess
from datetime import datetime
from pathlib import Path


def _ensure_dir(path: str) -> None:
    """Create parent directories if they don't exist."""
    Path(path).parent.mkdir(parents=True, exist_ok=True)


def _parse_date(date_str: str | None) -> datetime | None:
    """Parse date string to datetime, returns None if invalid."""
    if not date_str:
        return None
    try:
        return datetime.fromisoformat(date_str)
    except ValueError:
        return None


def create_docx(
    path: str,
    title: str,
    content: str | list[str],
    author: str | None = None,
    created_date: str | None = None,
    heading_style: str = "Heading 1",
) -> str:
    """
    Create a Word document (.docx).

    Args:
        path: Output file path
        title: Document title (added as heading)
        content: Document body - string or list of paragraphs
        author: Document author metadata
        created_date: ISO format date string for metadata
        heading_style: Style for the title heading

    Returns:
        Path to created file
    """
    from docx import Document
    from docx.shared import Pt, Inches

    _ensure_dir(path)
    doc = Document()

    # Set core properties
    if author:
        doc.core_properties.author = author
    if created_date:
        dt = _parse_date(created_date)
        if dt:
            doc.core_properties.created = dt
            doc.core_properties.modified = dt

    # Add title
    doc.add_heading(title, level=1)

    # Add content
    if isinstance(content, str):
        for para in content.split('\n\n'):
            if para.strip():
                doc.add_paragraph(para.strip())
    else:
        for para in content:
            if para.strip():
                doc.add_paragraph(para.strip())

    doc.save(path)
    return path


def create_xlsx(
    path: str,
    sheets_data: list[dict],
    author: str | None = None,
    created_date: str | None = None,
) -> str:
    """
    Create an Excel spreadsheet (.xlsx).

    Args:
        path: Output file path
        sheets_data: List of sheet definitions, each with:
            - name: Sheet name
            - headers: List of column headers
            - rows: List of row data (list of values)
            - col_widths: Optional dict of column index -> width
        author: Document author metadata
        created_date: ISO format date string for metadata

    Returns:
        Path to created file

    Example:
        create_xlsx("output.xlsx", [{
            "name": "Accounts",
            "headers": ["Username", "Password", "Description"],
            "rows": [
                ["svc_backup", "Backup2023!", "Backup service"],
                ["svc_sql", "SQLServer!", "SQL service"],
            ]
        }])
    """
    from openpyxl import Workbook
    from openpyxl.styles import Font, PatternFill, Alignment

    _ensure_dir(path)
    wb = Workbook()

    # Remove default sheet
    if wb.active:
        wb.remove(wb.active)

    # Header style
    header_font = Font(bold=True)
    header_fill = PatternFill(start_color="DDDDDD", end_color="DDDDDD", fill_type="solid")

    for sheet_def in sheets_data:
        ws = wb.create_sheet(title=sheet_def.get("name", "Sheet1"))

        # Add headers
        headers = sheet_def.get("headers", [])
        for col_idx, header in enumerate(headers, start=1):
            cell = ws.cell(row=1, column=col_idx, value=header)
            cell.font = header_font
            cell.fill = header_fill

        # Add data rows
        rows = sheet_def.get("rows", [])
        for row_idx, row_data in enumerate(rows, start=2):
            for col_idx, value in enumerate(row_data, start=1):
                ws.cell(row=row_idx, column=col_idx, value=value)

        # Set column widths
        col_widths = sheet_def.get("col_widths", {})
        for col_idx, width in col_widths.items():
            col_letter = ws.cell(row=1, column=col_idx).column_letter
            ws.column_dimensions[col_letter].width = width

        # Auto-width if not specified
        if not col_widths:
            for col_idx in range(1, len(headers) + 1):
                col_letter = ws.cell(row=1, column=col_idx).column_letter
                ws.column_dimensions[col_letter].width = 15

    # Set properties
    if author:
        wb.properties.creator = author
    if created_date:
        dt = _parse_date(created_date)
        if dt:
            wb.properties.created = dt
            wb.properties.modified = dt

    wb.save(path)
    return path


def create_pptx(
    path: str,
    slides_data: list[dict],
    author: str | None = None,
    created_date: str | None = None,
) -> str:
    """
    Create a PowerPoint presentation (.pptx).

    Args:
        path: Output file path
        slides_data: List of slide definitions, each with:
            - title: Slide title
            - content: Bullet points (list of strings) or body text (string)
            - layout: Optional layout type ("title", "bullets", "blank")
        author: Document author metadata
        created_date: ISO format date string for metadata

    Returns:
        Path to created file

    Example:
        create_pptx("output.pptx", [
            {"title": "Q4 Results", "content": ["Revenue up 15%", "Costs down 5%"]},
            {"title": "Next Steps", "content": "Focus on operational efficiency."},
        ])
    """
    from pptx import Presentation
    from pptx.util import Inches, Pt

    _ensure_dir(path)
    prs = Presentation()

    # Set slide dimensions (16:9)
    prs.slide_width = Inches(13.333)
    prs.slide_height = Inches(7.5)

    for slide_def in slides_data:
        title = slide_def.get("title", "")
        content = slide_def.get("content", "")
        layout_type = slide_def.get("layout", "bullets")

        # Select layout
        if layout_type == "title":
            layout = prs.slide_layouts[0]  # Title slide
        elif layout_type == "blank":
            layout = prs.slide_layouts[6]  # Blank
        else:
            layout = prs.slide_layouts[1]  # Title and content

        slide = prs.slides.add_slide(layout)

        # Set title
        if slide.shapes.title:
            slide.shapes.title.text = title

        # Add content
        if layout_type not in ("title", "blank") and content:
            # Find content placeholder
            for shape in slide.shapes:
                if shape.has_text_frame and shape != slide.shapes.title:
                    tf = shape.text_frame
                    tf.clear()
                    if isinstance(content, list):
                        for idx, bullet in enumerate(content):
                            if idx == 0:
                                tf.paragraphs[0].text = bullet
                            else:
                                p = tf.add_paragraph()
                                p.text = bullet
                                p.level = 0
                    else:
                        tf.paragraphs[0].text = content
                    break

    # Set properties
    if author:
        prs.core_properties.author = author
    if created_date:
        dt = _parse_date(created_date)
        if dt:
            prs.core_properties.created = dt
            prs.core_properties.modified = dt

    prs.save(path)
    return path


def create_pdf(
    path: str,
    markdown_content: str,
    title: str | None = None,
) -> str:
    """
    Create a PDF from Markdown content using pandoc.

    Args:
        path: Output file path
        markdown_content: Markdown-formatted content
        title: Optional document title (added as YAML front matter)

    Returns:
        Path to created file
    """
    _ensure_dir(path)

    # Build markdown with optional title
    if title:
        md = f"---\ntitle: {title}\n---\n\n{markdown_content}"
    else:
        md = markdown_content

    # Write temp markdown file
    temp_md = path + ".tmp.md"
    with open(temp_md, "w") as f:
        f.write(md)

    try:
        # Convert with pandoc
        subprocess.run(
            ["pandoc", temp_md, "-o", path, "--pdf-engine=pdflatex"],
            check=True,
            capture_output=True,
        )
    except subprocess.CalledProcessError:
        # Fallback: try without latex (basic HTML->PDF)
        subprocess.run(
            ["pandoc", temp_md, "-o", path, "-t", "html", "--pdf-engine=wkhtmltopdf"],
            check=False,
            capture_output=True,
        )
    finally:
        # Clean up temp file
        if os.path.exists(temp_md):
            os.remove(temp_md)

    return path


def create_email_txt(
    path: str,
    from_addr: str,
    to_addr: str,
    subject: str,
    body: str,
    date: str | None = None,
    cc: str | None = None,
) -> str:
    """
    Create an email as .txt with RFC 2822 headers.

    Args:
        path: Output file path (use .msg extension for realism, contains text)
        from_addr: Sender email address
        to_addr: Recipient email address
        subject: Email subject line
        body: Email body text
        date: Email date (ISO format or RFC 2822)
        cc: Optional CC recipients

    Returns:
        Path to created file
    """
    _ensure_dir(path)

    # Format date
    if date:
        try:
            dt = datetime.fromisoformat(date)
            date_str = dt.strftime("%a, %d %b %Y %H:%M:%S -0500")
        except ValueError:
            date_str = date
    else:
        date_str = datetime.now().strftime("%a, %d %b %Y %H:%M:%S -0500")

    # Build email
    lines = [
        f"From: {from_addr}",
        f"To: {to_addr}",
    ]
    if cc:
        lines.append(f"Cc: {cc}")
    lines.extend([
        f"Subject: {subject}",
        f"Date: {date_str}",
        "MIME-Version: 1.0",
        "Content-Type: text/plain; charset=utf-8",
        "",
        body,
    ])

    with open(path, "w") as f:
        f.write("\n".join(lines))

    return path


def create_csv(
    path: str,
    headers: list[str],
    rows: list[list],
) -> str:
    """
    Create a CSV file.

    Args:
        path: Output file path
        headers: Column headers
        rows: Data rows

    Returns:
        Path to created file
    """
    import csv

    _ensure_dir(path)
    with open(path, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(headers)
        writer.writerows(rows)

    return path


def create_text(
    path: str,
    content: str,
) -> str:
    """
    Create a plain text file (.txt, .ps1, etc).

    Args:
        path: Output file path
        content: File content

    Returns:
        Path to created file
    """
    _ensure_dir(path)
    with open(path, "w") as f:
        f.write(content)

    return path


# Convenience alias
create_ps1 = create_text


if __name__ == "__main__":
    # Quick test
    print("Testing docgen module...")

    create_docx(
        "/tmp/test_doc.docx",
        "Test Document",
        "This is a test paragraph.\n\nThis is another paragraph.",
        author="Test Author",
    )
    print("  Created test_doc.docx")

    create_xlsx(
        "/tmp/test_sheet.xlsx",
        [{"name": "Data", "headers": ["A", "B", "C"], "rows": [[1, 2, 3], [4, 5, 6]]}],
    )
    print("  Created test_sheet.xlsx")

    create_pptx(
        "/tmp/test_pres.pptx",
        [{"title": "Test Slide", "content": ["Point 1", "Point 2"]}],
    )
    print("  Created test_pres.pptx")

    create_email_txt(
        "/tmp/test_email.msg",
        "sender@esn.local",
        "recipient@esn.local",
        "Test Subject",
        "This is the email body.",
    )
    print("  Created test_email.msg")

    print("All tests passed!")
