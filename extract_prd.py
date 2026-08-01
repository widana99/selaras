import win32com.client
import os

word = win32com.client.Dispatch("Word.Application")
word.Visible = False
doc_path = os.path.abspath("Selaras_PRD.docx")
doc = word.Documents.Open(doc_path)
text = doc.Content.Text
doc.Close()
word.Quit()

with open("prd_text.txt", "w", encoding="utf-8") as f:
    f.write(text)

print("Extracted successfully, length:", len(text))
