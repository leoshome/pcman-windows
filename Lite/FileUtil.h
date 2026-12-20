#ifndef _FILE_UTIL_H_INCLUDED_
#define _FILE_UTIL_H_INCLUDED_

#include <windows.h>

inline BOOL IsFileExist(LPCTSTR path)
{
	return GetFileAttributes(path) != -1;
}

// Copies everything under "from" that does not exist under "to". Files already
// in "to" are never overwritten. Both paths must end with a backslash.
inline void CopyMissingFiles(const CString& from, const CString& to)
{
	CFileFind finder;
	BOOL found = finder.FindFile(from + "*.*");
	if (found)
		CreateDirectory(to, NULL);
	while (found)
	{
		found = finder.FindNextFile();
		if (finder.IsDots())
			continue;
		const CString target = to + finder.GetFileName();
		if (finder.IsDirectory())
			CopyMissingFiles(finder.GetFilePath() + "\\", target + "\\");
		else
			CopyFile(finder.GetFilePath(), target, TRUE);
	}
}

#endif
