import { useEffect, useMemo, useRef, useState } from "react"
import type { Menu } from "../domain/Menu"
import { MenuStore } from "../store"

const store = new MenuStore()

const emptyMenu: Menu = {
  id: "",
  title: "",
  path: "",
  icon: "",
  parentId: null,
  order: 0,
  enabled: true,
}

function buildTree(
  menus: Menu[],
  parentId: string | null = null,
): TreeMenu[]{

  return menus
    .filter(
      menu=>menu.parentId===parentId,
    )
    .sort(
      (a,b)=>a.order-b.order,
    )
    .map(menu=>({

      ...menu,

      children:buildTree(
        menus,
        menu.id,
      ),

    }))

}

function flattenTree(

  nodes:TreeMenu[],

  expanded:Set<string>,

  depth=0,

): (TreeMenu & {depth:number})[]{

  const rows=[]

  for(const node of nodes){

    rows.push({

      ...node,

      depth,

    })

    if(

      expanded.has(node.id)

      &&

      node.children.length

    ){

      rows.push(

        ...flattenTree(

          node.children,

          expanded,

          depth+1,

        )

      )

    }

  }

  return rows

}


interface TreeMenu extends Menu{
  children:TreeMenu[]
}

export function MenuPage() {

  const [state, setState] =
    useState(store.getState())

  const [draftMenu,setDraftMenu]=
    useState<Menu|null>(null)

  const [recentAccess,setRecentAccess]=
    useState<string[]>([])

  const [quickFilter,setQuickFilter]=
    useState<"all"|"root"|"parent"|"leaf">("all")

  const [activity,setActivity]=
    useState<string[]>([])

  const [menuVersion,setMenuVersion]=
    useState(1)

  const [form, setForm] =
    useState<Menu>(emptyMenu)

  const [editingId, setEditingId] =
    useState<string | null>(null)

  const [loading, setLoading] =
    useState(false)

  const [saving, setSaving] =
    useState(false)

  const [menuBookmarks,setMenuBookmarks]=
    useState<Set<string>>(new Set())

  const [menuColor,setMenuColor]=
    useState<Record<string,string>>({})

  const [usageCounter,setUsageCounter]=
    useState<Record<string,number>>({})

  const [dragState,setDragState]=
    useState<{
      source:string|null
      target:string|null
    }>({
      source:null,
      target:null,
    })

  const [isMobile,setIsMobile]=
    useState(false)

  const [scrollTop,setScrollTop]=
    useState(0)

  const [hiddenColumns,setHiddenColumns]=
    useState<Set<string>>(new Set())

  const [compactMode,setCompactMode]=
    useState(false)

  const [autoRefresh,setAutoRefresh]=
    useState(false)

  const [refreshSeconds,setRefreshSeconds]=
    useState(60)

  const [density,setDensity]=
    useState<"comfortable"|"compact">("comfortable")

  const [showDisabled,setShowDisabled]=
    useState(true)

  const [dirty,setDirty]=
    useState(false)

  const [lastReload,setLastReload]=
    useState<Date|null>(null)

  const [search, setSearch] =
    useState("")

  const [searchKeyword,setSearchKeyword]=
    useState("")

  const [statusFilter, setStatusFilter] =
    useState<"all"|"enabled"|"disabled">("all")

  const [page, setPage] =
    useState(1)

  const [pageSize, setPageSize] =
    useState(10)

  const [expanded, setExpanded] =
    useState<Set<string>>(new Set())

  const [selectedMenus,setSelectedMenus]=
    useState<Set<string>>(new Set())

  const [favoriteMenus,setFavoriteMenus]=
    useState<Set<string>>(new Set())

  const [recentMenu,setRecentMenu]=
    useState<string | null>(null)

  const [lastDeleted,setLastDeleted]=
    useState<Menu[]>([])

  const [contextMenu,setContextMenu]=
    useState<{
      x:number
      y:number
      menu:Menu|null
    }|null>(null)

  const [inlineRename,setInlineRename]=
    useState<string|null>(null)

  

  const [recentEdited,setRecentEdited]=
    useState<string|null>(null)

  const [undoStack,setUndoStack]=
    useState<Menu[][]>([])

  const [redoStack,setRedoStack]=
    useState<Menu[][]>([])

  const [recycleBin,setRecycleBin]=
    useState<Menu[]>([])

  const [history,setHistory]=
    useState<string[]>([])

  const [version,setVersion]=
    useState(1)

  const [lastAction,setLastAction]=
    useState("")

  const [toast, setToast] =
    useState<{
      type:"success"|"error"
      message:string
    }|null>(null)

  const inputRef =
    useRef<HTMLInputElement>(null)

  async function reload() {
    setLoading(true)
    await store.load()
    setState(store.getState())

    setLastReload(new Date())
    setLoading(false)
  }

  useEffect(() => {
    void reload()
    inputRef.current?.focus()
  }, [])

  const statistics=useMemo(()=>({

    total:state.menus.length,

    enabled:state.menus.filter(
      m=>m.enabled,
    ).length,

    disabled:state.menus.filter(
      m=>!m.enabled,
    ).length,

    root:state.menus.filter(
      m=>m.parentId===null,
    ).length,

    child:state.menus.filter(
      m=>m.parentId!==null,
    ).length,

  }),[state])

  const filteredMenus=useMemo(()=>{

    return state.menus.filter(menu=>{

      const status=

        statusFilter==="all"

        ||(

          statusFilter==="enabled"

          ?menu.enabled

          :!menu.enabled

        )

      const keyword=

        menu.title
        .toLowerCase()
        .includes(search.toLowerCase())

        ||

        menu.path
        .toLowerCase()
        .includes(search.toLowerCase())

        ||

        menu.id
        .toLowerCase()
        .includes(search.toLowerCase())

      return status&&keyword

    })

  },[
    state,
    search,
    statusFilter,
  ])

  async function submit(){

    try{

      setSaving(true)

      if(editingId){

        await store.update(form)

      }else{

        await store.create(form)

      }

      setToast({

        type:"success",

        message:"Menu saved.",

      })

      setDirty(true)
    setForm(emptyMenu)

      setEditingId(null)

      setRecentMenu(form.id)



      await reload()

    }catch{

      setToast({

        type:"error",

        message:"Save failed.",

      })

    }finally{

      setSaving(false)

    }

  }

  function cancelEdit(){

    setEditingId(null)

    setForm(emptyMenu)

  }

  const treeMenus=useMemo(

    ()=>buildTree(
      filteredMenus,
    ),

    [filteredMenus],

  )

  const visibleMenus=useMemo(

    ()=>flattenTree(

      treeMenus,

      expanded,

    ),

    [

      treeMenus,

      expanded,

    ],

  )

  function toggleExpand(

    id:string,

  ){

    setExpanded(prev=>{

      const next=new Set(prev)

      if(next.has(id)){

        next.delete(id)

      }else{

        next.add(id)

      }

      return next

    })

  }

  function expandAll(){

    setExpanded(

      new Set(

        state.menus.map(

          m=>m.id,

        ),

      ),

    )

  }

  function collapseAll(){

    setExpanded(

      new Set(),

    )

  }
  return (

    <section
      data-menu-page="true"
      className="mx-auto max-w-7xl space-y-6"
    >

      <header className="flex items-center justify-between">

        <div>

          <h1 className="text-3xl font-bold">
            Menu Management
          </h1>

          <p className="text-muted-foreground">
            ERP Menu Manager
          </p>

        </div>

      </header>

      <div className="flex flex-wrap gap-2">

        <button
          className="rounded border px-3 py-2"
          onClick={expandAll}
        >
          Expand All
        </button>

        <button
          className="rounded border px-3 py-2"
          onClick={collapseAll}
        >
          Collapse All
        </button>

      </div>

      <div className="grid grid-cols-5 gap-4">

        <div className="rounded border p-3">
          <div className="text-xs">Total</div>
          <div className="text-2xl font-bold">
            {statistics.total}
          </div>
        </div>

        <div className="rounded border p-3">
          <div className="text-xs">Root</div>
          <div className="text-2xl font-bold">
            {statistics.root}
          </div>
        </div>

        <div className="rounded border p-3">
          <div className="text-xs">Sub</div>
          <div className="text-2xl font-bold">
            {statistics.child}
          </div>
        </div>

        <div className="rounded border p-3">
          <div className="text-xs text-green-600">
            Enabled
          </div>
          <div className="text-2xl font-bold">
            {statistics.enabled}
          </div>
        </div>

        <div className="rounded border p-3">
          <div className="text-xs text-red-600">
            Disabled
          </div>
          <div className="text-2xl font-bold">
            {statistics.disabled}
          </div>
        </div>

      </div>

    

{toast&&(

<div
className={
toast.type==="success"
?
"fixed bottom-4 right-4 rounded bg-green-600 px-4 py-2 text-white"
:
"fixed bottom-4 right-4 rounded bg-red-600 px-4 py-2 text-white"
}
>

{toast.message}

</div>

)}

</section>

  )

}