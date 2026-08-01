$word = New-Object -ComObject Word.Application
$word.Visible = $false
$doc = $word.Documents.Open('c:\Users\Lenovo\project\Manage-diri\Selaras_PRD.docx')
$text = $doc.Content.Text
$doc.Close()
$word.Quit()
[System.IO.File]::WriteAllText('c:\Users\Lenovo\project\Manage-diri\prd_text.txt', $text)
Write-Host "Done! Text length: "$text.Length
