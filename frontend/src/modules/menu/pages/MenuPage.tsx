import { useEffect, useMemo, useRef, useState } from "react"

import { IconPicker } from "@/shared/ui/molecules/IconPicker"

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
  component: null,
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

  nodes: TreeMenu[],

  expanded:Set<string>,

  depth=0,

): FlatTreeMenu[]{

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


interface TreeMenu extends Menu {
  children: TreeMenu[]
}

interface FlatTreeMenu extends TreeMenu {
  depth: number
}


interface ParentOption{
  id:string
  label:string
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

  const [menuModalOpen,setMenuModalOpen] =
    useState(false)

  const [importModalOpen,setImportModalOpen] =
    useState(false)

  const [importRows,setImportRows] =
    useState<Menu[]>([])

  const [importError,setImportError] =
    useState("")

  const [importing,setImporting] =
    useState(false)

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

  const [dropPosition,setDropPosition]=useState<
    "before"|"inside"|"after"
>("inside")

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


  function parseCsvLine(line:string){

    const result:string[]=[]
    let current=""
    let quoted=false

    for(let i=0;i<line.length;i++){

      const char=line[i]

      if(char==='"'){

        if(quoted && line[i+1]==='"'){
          current+='"'
          i++
        }else{
          quoted=!quoted
        }

        continue
      }

      if(char==="," && !quoted){

        result.push(current.trim())
        current=""

      }else{

        current+=char

      }

    }

    result.push(current.trim())

    return result

  }

  function parseMenuCsv(text:string){

    const lines=text
      .replace(/^\uFEFF/,"")
      .split(/\r?\n/)
      .map(line=>line.trim())
      .filter(Boolean)

    if(lines.length<2){
      throw new Error(
        "CSV harus memiliki header dan minimal satu data."
      )
    }

    const headers=parseCsvLine(lines[0])
      .map(value=>value.toLowerCase())

    const required=[
      "code",
      "title",
      "path",
      "parent",
      "order",
      "enabled",
    ]

    for(const field of required){

      if(!headers.includes(field)){
        throw new Error(
          "Kolom wajib tidak ditemukan: "+field
        )
      }

    }

    const index=(name:string)=>
      headers.indexOf(name)

    return lines.slice(1).map((line,rowIndex)=>{

      const values=parseCsvLine(line)

      const code=values[index("code")] ?? ""
      const title=values[index("title")] ?? ""
      const path=values[index("path")] ?? ""
      const parent=values[index("parent")] ?? ""
      const orderValue=values[index("order")] ?? "0"
      const enabledValue=(
        values[index("enabled")] ?? "true"
      ).toLowerCase()

      if(!code || !title){

        throw new Error(
          `Baris ${rowIndex+2}: code dan title wajib.`
        )

      }

      const order=Number(orderValue)

      if(!Number.isFinite(order) || order<0){

        throw new Error(
          `Baris ${rowIndex+2}: order tidak valid.`
        )

      }

      return {
        id:code,
        code,
        title,
        path,
        icon:"",
        parentId:parent || null,
        order,
        enabled:
          enabledValue==="true" ||
          enabledValue==="1" ||
          enabledValue==="yes",
      }

    })

  }

  async function handleImportFile(file:File){

    try{

      setImportError("")

      const rows=parseMenuCsv(
        await file.text()
      )

      const ids=new Set(
        state.menus.map(menu=>menu.id)
      )

      for(const row of rows){

        if(
          row.parentId &&
          !ids.has(row.parentId) &&
          !rows.some(
            item=>item.id===row.parentId
          )
        ){

          throw new Error(
            `Parent "${row.parentId}" tidak ditemukan untuk "${row.title}".`
          )

        }

      }

      setImportRows(rows)

    }catch(error){

      setImportRows([])

      setImportError(
        error instanceof Error
          ? error.message
          : "CSV tidak valid."
      )

    }

  }

  async function importMenus(){

    if(!importRows.length){
      return
    }

    try{

      setImporting(true)
      setImportError("")

      const importedIds = new Map<string, string>()

  for(const menu of importRows){

    let parentId = menu.parentId

    if(parentId){

      const importedParent =
        importedIds.get(parentId)

      if(importedParent){

        parentId = importedParent

      }else{

        const existingParent =
          state.menus.find(
            item =>
              item.id === parentId
          )

        if(!existingParent){

          throw new Error(
            `Parent "${parentId}" belum ditemukan.`
          )

        }

        parentId = existingParent.id

      }

    }

    const existing =
      state.menus.find(
        item => item.id === menu.id
      )

    const payload = {
      ...menu,
      parentId,
    }

    if(existing){

      await store.update({
        ...existing,
        ...payload,
      })

      importedIds.set(
        menu.id,
        existing.id,
      )

    }else{

      await store.create(
        payload,
      )

      const latest =
        store.getState().menus

      const created =
        latest.find(
          item =>
            item.title === menu.title &&
            item.path === menu.path
        )

      if(created){

        importedIds.set(
          menu.id,
          created.id,
        )

      }

    }

  }

  await reload()

      setToast({
        type:"success",
        message:
          `${importRows.length} menu berhasil diimport.`,
      })

      setImportRows([])
      setImportModalOpen(false)

    }catch(error){

      setImportError(
        error instanceof Error
          ? error.message
          : "Import gagal."
      )

    }finally{

      setImporting(false)

    }

  }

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

      if(form.parentId){

        setExpanded(prev=>{

          const next=new Set(prev)

          if(form.parentId){
            next.add(form.parentId)
          }

          return next

        })

      }

      setSelectedMenus(

        new Set([form.id]),

      )

      setForm(emptyMenu)

      setEditingId(null)

      setMenuModalOpen(false)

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

  function openCreateMenu(){

    setEditingId(null)

    setForm({
      ...emptyMenu,
    })

    setMenuModalOpen(true)

  }

  function openEditMenu(menu:Menu){

    setEditingId(menu.id)

    setForm({
      ...menu,
      parentId:menu.parentId ?? null,
    })

    setMenuModalOpen(true)

  }

  function closeMenuModal(){

    if(saving){
      return
    }

    setMenuModalOpen(false)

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

  const parentOptions=useMemo(()=>{

    const descendants=new Set<string>()

    if(form.id){

      const collect=(parentId:string)=>{
        state.menus
          .filter(
            menu=>menu.parentId===parentId,
          )
          .forEach(menu=>{
            if(descendants.has(menu.id)){
              return
            }

            descendants.add(menu.id)
            collect(menu.id)
          })
      }

      collect(form.id)

    }

    const options: ParentOption[]=[]

    const visited=new Set<string>()

    const addBranch=(
      parentId:string|null,
      depth:number,
    )=>{

      state.menus
        .filter(
          menu=>menu.parentId===parentId,
        )
        .sort(
          (a,b)=>a.order-b.order,
        )
        .forEach(menu=>{

          if(
            menu.id===form.id ||
            descendants.has(menu.id) ||
            visited.has(menu.id)
          ){
            return
          }

          visited.add(menu.id)

          options.push({
            id:menu.id,
            label:
              `${"  ".repeat(depth)}${
                depth > 0
                  ? "└─ "
                  : ""
              }${menu.title}`,
          })

          addBranch(
            menu.id,
            depth+1,
          )

        })

    }

    addBranch(null,0)

    state.menus
      .filter(
        menu=>
          !visited.has(menu.id) &&
          menu.id!==form.id &&
          !descendants.has(menu.id),
      )
      .sort(
        (a,b)=>a.order-b.order,
      )
      .forEach(menu=>{

        options.push({
          id:menu.id,
          label:menu.title,
        })

      })

    return options

  },[state.menus,form.id])

  function hasChildren(id:string){

    return state.menus.some(

      m=>m.parentId===id,

    )

  }

  function childCount(id:string){

    return state.menus.filter(

      m=>m.parentId===id,

    ).length

  }

  function toggleSelect(id:string){

    setSelectedMenus(prev=>{

      const next=new Set(prev)

      next.has(id)
      ?next.delete(id)
      :next.add(id)

      return next

    })

  }

  function selectAll(){

    setSelectedMenus(

      new Set(

        visibleMenus.map(

          m=>m.id,

        ),

      ),

    )

  }

  function clearSelection(){

    setSelectedMenus(

      new Set(),

    )

  }

  async function bulkEnable(){

    for(const id of selectedMenus){

      const menu=

        state.menus.find(

          m=>m.id===id,

        )

      if(menu){

        await store.update({

          ...menu,

          enabled:true,

        })

      }

    }


      await reload()

  }

  async function bulkDisable(){

    for(const id of selectedMenus){

      const menu=

        state.menus.find(

          m=>m.id===id,

        )

      if(menu){

        await store.update({

          ...menu,

          enabled:false,

        })

      }

    }


      await reload()

  }

  async function bulkDelete(){

    const deleted=[]

    for(const id of selectedMenus){

      const menu=

        state.menus.find(

          m=>m.id===id,

        )

      if(menu){

        deleted.push(menu)

        await store.delete(id)

      }

    }

    setLastDeleted(deleted)

    clearSelection()


      await reload()

  }

  async function duplicateMenu(

    menu:Menu,

  ){

    await store.create({

      ...menu,

      id:

      menu.id+

      "_copy_"+

      Date.now(),

    })


      await reload()

  }

  async function copyPath(

    menu:Menu,

  ){

    await navigator.clipboard.writeText(

      menu.path,

    )

    setToast({

      type:"success",

      message:"Path copied.",

    })

  }

  function exportJson(){

    const blob=new Blob(

      [

        JSON.stringify(

          state.menus,

          null,

          2,

        ),

      ],

      {

        type:"application/json",

      },

    )

    const url=

      URL.createObjectURL(blob)

    const a=

      document.createElement("a")

    a.href=url

    a.download="menus.json"

    a.click()

    URL.revokeObjectURL(url)

  }

  function toggleFavorite(id:string){

    setFavoriteMenus(prev=>{

      const next=new Set(prev)

      next.has(id)
      ?next.delete(id)
      :next.add(id)

      return next

    })

  }

  function moveUp(menu:Menu){

    if(menu.order<=0)return

    void store.update({

      ...menu,

      order:menu.order-1,

    }).then(reload)

  }

  function moveDown(menu:Menu){

    void store.update({

      ...menu,

      order:menu.order+1,

    }).then(reload)

  }

  function expandLevel(level:number){

    const next=new Set<string>()

    function walk(nodes: TreeMenu[],depth:number){

      for(const node of nodes){

        if(depth<level){

          next.add(node.id)

        }

        walk(node.children,depth+1)

      }

    }

    walk(treeMenus,0)

    setExpanded(next)

  }

  function collapseLevel(level:number){

    setExpanded(prev=>{

      const next=new Set(prev)

      function walk(nodes:any[],depth:number){

        for(const node of nodes){

          if(depth>=level){

            next.delete(node.id)

          }

          walk(node.children,depth+1)

        }

      }

      walk(treeMenus,0)

      return next

    })

  }

  function isCircularParent(

    menuId:string,

    parentId:string|null,

  ){

    if(parentId===null)return false

    if(parentId==menuId)return true

    const map=new Map(

      state.menus.map(

        m=>[m.id,m.parentId],

      ),

    )

    let current:string | null | undefined = parentId

    while(current){

      if(current===menuId){

        return true

      }

      current=map.get(current)

    }

    return false

  }

  function isCircularReference(

    menuId:string,

    parentId:string|null,

  ){

    if(parentId===null){

      return false

    }

    if(parentId===menuId){

      return true

    }

    const lookup=new Map(

      state.menus.map(

        menu=>[
          menu.id,
          menu.parentId,
        ],

      ),

    )

    let current:string | null | undefined = parentId

    while(current){

      if(current===menuId){

        return true

      }

      current=

        lookup.get(current)

    }

    return false

  }



  useEffect(()=>{

    localStorage.setItem(

      "menu-expand",

      JSON.stringify(

        [...expanded],

      ),

    )

  },[expanded])

  useEffect(()=>{

    localStorage.setItem(

      "menu-search",

      search,

    )

  },[search])

  useEffect(()=>{

    localStorage.setItem(

      "menu-status",

      statusFilter,

    )

  },[statusFilter])

  useEffect(()=>{

    if(!recentMenu){

      return

    }

    const lookup=new Map(

      state.menus.map(

        m=>[m.id,m.parentId],

      ),

    )

    const next=new Set(expanded)

    let current=

      lookup.get(recentMenu)

      ??null

    while(current){

      next.add(current)

      current=

        lookup.get(current)

        ??null

    }

    setExpanded(next)

    setSelectedMenus(

      new Set([recentMenu]),

    )

    requestAnimationFrame(()=>{

      const row=document.querySelector(

        `[data-menu-id="${recentMenu}"]`

      )

      if(row){

        row.scrollIntoView({

          behavior:"smooth",

          block:"center",

        })

      }

    })

  },[

    recentMenu,

    state.menus,

  ])



  function getDescendants(

    id:string,

  ){

    const ids:string[]=[]

    function walk(parent:string){

      for(const menu of state.menus){

        if(menu.parentId===parent){

          ids.push(menu.id)

          walk(menu.id)

        }

      }

    }

    walk(id)

    return ids

  }

  async function deleteRecursive(

    id:string,

  ){

    const ids=[

      id,

      ...getDescendants(id),

    ]

    for(const current of ids.reverse()){

      await store.delete(current)

    }

    await reload()

  }

  function buildMenuPath(id:string){

    const names:string[]=[]

    let current: Menu | undefined =

      state.menus.find(

        m=>m.id===id,

      )

    while(current){

      const node=current

      names.unshift(node.title)

      current=node.parentId
        ?state.menus.find(
            m=>m.id===node.parentId,
          )
        :undefined

    }

    return names.join(" / ")

  }

  async function bulkDuplicate(){

    for(const id of selectedMenus){

      const menu=

        state.menus.find(

          m=>m.id===id,

        )

      if(!menu)continue

      await store.create({

        ...menu,

        id:

          menu.id+

          "_copy_"+

          Date.now(),

      })

    }

    await reload()

  }

  function exportSelected(){

    const rows=

      state.menus.filter(

        m=>selectedMenus.has(m.id),

      )

    const blob=new Blob(

      [

        JSON.stringify(

          rows,

          null,

          2,

        ),

      ],

      {

        type:"application/json",

      },

    )

    const url=

      URL.createObjectURL(blob)

    const a=

      document.createElement("a")

    a.href=url

    a.download="selected-menu.json"

    a.click()

    URL.revokeObjectURL(url)

  }

  useEffect(()=>{

    const pageSize=

      Number(

        localStorage.getItem(

          "menu-page-size",

        ),

      )

    if(pageSize){

      setPageSize(pageSize)

    }

  },[])

  useEffect(()=>{

    localStorage.setItem(

      "menu-page-size",

      String(pageSize),

    )

  },[pageSize])

  useEffect(()=>{

    function handler(

      e:KeyboardEvent,

    ){

      if(

        e.ctrlKey&&

        e.key==="f"

      ){

        e.preventDefault()

        inputRef.current?.focus()

      }

      if(e.key==="Home"){

        window.scrollTo({

          top:0,

          behavior:"smooth",

        })

      }

      if(e.key==="End"){

        window.scrollTo({

          top:

          document.body.scrollHeight,

          behavior:"smooth",

        })

      }

    }

    window.addEventListener(

      "keydown",

      handler,

    )

    return()=>window.removeEventListener(

      "keydown",

      handler,

    )

  },[])

  async function softDelete(

    menu:Menu,

  ){

    setRecycleBin(prev=>[

      menu,

      ...prev,

    ])

    setHistory(prev=>[

      "DELETE : "+menu.title,

      ...prev,

    ])

    setLastAction("Delete")

    setVersion(v=>v+1)

    await store.delete(menu.id)

    await reload()

  }

  async function restoreMenu(

    menu:Menu,

  ){

    await store.create(menu)

    setRecycleBin(prev=>

      prev.filter(

        m=>m.id!==menu.id,

      )

    )

    setHistory(prev=>[

      "RESTORE : "+menu.title,

      ...prev,

    ])

    setLastAction("Restore")

    setVersion(v=>v+1)

    await reload()

  }

  function permanentDelete(

    id:string,

  ){

    setRecycleBin(prev=>

      prev.filter(

        m=>m.id!==id,

      )

    )

  }

  async function importTree(

    json:string,

  ){

    const rows:Menu[]=

      JSON.parse(json)

    const used=

      new Set(

        state.menus.map(

          m=>m.id,

        ),

      )

    for(const row of rows){

      let next=row.id

      while(

        used.has(next)

      ){

        next+="_copy"

      }

      await store.create({

        ...row,

        id:next,

      })

      used.add(next)

    }

    setHistory(prev=>[

      "IMPORT TREE",

      ...prev,

    ])

    setVersion(v=>v+1)

    await reload()

  }

  function previewMenu(

    menu:Menu,

  ){

    return [

      menu.title,

      menu.path,

      menu.icon,

      menu.enabled

        ?"Enabled"

        :"Disabled",

    ].join(" • ")

  }

  function parentLabel(

    id:string|null,

  ){

    if(id===null){

      return "-"

    }

    return state.menus.find(
      m=>m.id===id,
    )?.title ?? "-"

  }

  function childrenOf(id:string){

    return state.menus.filter(

      menu=>menu.parentId===id,

    )

  }

  async function recursiveEnable(id:string){

    const menu=

      state.menus.find(

        m=>m.id===id,

      )

    if(menu){

      await store.update({

        ...menu,

        enabled:true,

      })
    }

    for(const child of childrenOf(id)){

      await recursiveEnable(child.id)

    }

  }

  async function recursiveDisable(id:string){

    const menu=

      state.menus.find(

        m=>m.id===id,

      )

    if(menu){

      await store.update({

        ...menu,

        enabled:false,

      })
    }

    for(const child of childrenOf(id)){

      await recursiveDisable(child.id)

    }

  }

  useEffect(()=>{

    const saved=

      localStorage.getItem(

        "menu-density",

      )

    if(

      saved==="compact"

      ||

      saved==="comfortable"

    ){

      setDensity(saved)

    }

  },[])

  useEffect(()=>{

    localStorage.setItem(

      "menu-density",

      density,

    )

  },[density])

  useEffect(()=>{

    localStorage.setItem(

      "menu-show-disabled",

      String(showDisabled),

    )

  },[showDisabled])

  function sortFavoriteFirst(

    menus:any[],

  ){

    return [...menus].sort(

      (a,b)=>{

        const af=

          favoriteMenus.has(a.id)

        const bf=

          favoriteMenus.has(b.id)

        if(af===bf){

          return a.order-b.order

        }

        return af?-1:1

      }

    )

  }

  function subtreeIds(id:string){

    const ids=[id]

    function walk(parent:string){

      for(const menu of state.menus){

        if(menu.parentId===parent){

          ids.push(menu.id)

          walk(menu.id)

        }

      }

    }

    walk(id)

    return ids

  }

  async function duplicateSubtree(id:string){

    const ids=subtreeIds(id)

    for(const current of ids){

      const menu=

        state.menus.find(

          m=>m.id===current,

        )

      if(!menu)continue

      await store.create({

        ...menu,

        id:

          menu.id+

          "_copy_"+

          Date.now(),

      })

    }

    await reload()

  }

  async function moveSubtree(

    id:string,

    parentId:string|null,

  ){

    const menu=

      state.menus.find(

        m=>m.id===id,

      )

    if(!menu)return

    await store.update({

      ...menu,

      parentId,

    })

    await reload()

  }


async function moveBefore(
    sourceId:string,
    targetId:string,
){

    const source=state.menus.find(
        m=>m.id===sourceId,
    )

    const target=state.menus.find(
        m=>m.id===targetId,
    )

    if(!source||!target)return

    await store.update({
        ...source,
        parentId:target.parentId,
        order:target.order-1,
    })

    await reload()

}

async function moveAfter(
    sourceId:string,
    targetId:string,
){

    const source=state.menus.find(
        m=>m.id===sourceId,
    )

    const target=state.menus.find(
        m=>m.id===targetId,
    )

    if(!source||!target)return

    await store.update({
        ...source,
        parentId:target.parentId,
        order:target.order+1,
    })

    await reload()

}

async function moveRoot(
    sourceId:string,
){

    const source=state.menus.find(
        m=>m.id===sourceId,
    )

    if(!source)return

    await store.update({
        ...source,
        parentId:null,
    })

    await reload()

}


  function expandBranch(id:string){

    setExpanded(prev=>{

      const next=new Set(prev)

      let current:string | null | undefined=id

      while(current){

        next.add(current)

        current=

          state.menus.find(

            m=>m.id===current,

          )?.parentId

      }

      return next

    })

  }

  function collapseSibling(

    parentId:string|null,

  ){

    const next=new Set(expanded)

    for(const menu of state.menus){

      if(menu.parentId===parentId){

        next.delete(menu.id)

      }

    }

    setExpanded(next)

  }

  function exportCsv(){

    const rows=[

      "id,title,path,parent",

    ]

    for(const menu of state.menus){

      rows.push(

        [

          menu.id,

          menu.title,

          menu.path,

          menu.parentId??"",

        ].join(",")

      )

    }

    const blob=new Blob(

      [

        rows.join("\n"),

      ],

      {

        type:"text/csv",

      },

    )

    const url=

      URL.createObjectURL(blob)

    const a=

      document.createElement("a")

    a.href=url

    a.download="menu.csv"

    a.click()

    URL.revokeObjectURL(url)

  }

  function printTree(){

    window.print()

  }

  const treeSummary=useMemo(()=>{

    let maxDepth=0

    function walk(nodes:any[],depth=0){

      maxDepth=Math.max(

        maxDepth,

        depth,

      )

      for(const node of nodes){

        walk(

          node.children,

          depth+1,

        )

      }

    }

    walk(treeMenus)

    return{

      visible:visibleMenus.length,

      total:state.menus.length,

      maxDepth,

    }

  },[treeMenus,visibleMenus,state])

  function saveDraft(){

    setDraftMenu(form)

    localStorage.setItem(

      "menu-draft",

      JSON.stringify(form),

    )

  }

  function restoreDraft(){

    const raw=

      localStorage.getItem(

        "menu-draft",

      )

    if(!raw)return

    setForm(

      JSON.parse(raw),

    )

  }

  async function renameSubtree(

    id:string,

    prefix:string,

  ){

    const ids=subtreeIds(id)

    for(const current of ids){

      const menu=

        state.menus.find(

          m=>m.id===current,

        )

      if(!menu)continue

      await store.update({

        ...menu,

        title:

          prefix+

          menu.title,

      })

    }

    setMenuVersion(

      v=>v+1,

    )

    await reload()

  }

  async function restoreSubtree(){

    for(const menu of recycleBin){

      await store.create(menu)

    }

    setRecycleBin([])

    setActivity(prev=>[

      "Restore subtree",

      ...prev,

    ])

    await reload()

  }

  const quickActionItems=[

    "Create",

    "Duplicate",

    "Move",

    "Delete",

    "Export",

    "Import",

    "Expand",

    "Collapse",

  ]

  function trackRecentAccess(id:string){

    setRecentAccess(prev=>{

      const next=[
        id,
        ...prev.filter(
          item=>item!==id,
        ),
      ]

      return next.slice(0,10)

    })

  }

  function pinFavorite(id:string){

    toggleFavorite(id)

    trackRecentAccess(id)

  }

  function breadcrumbPath(id:string){

    const result:string[]=[]

    let current: Menu | undefined =

      state.menus.find(
        m=>m.id===id,
      )

    while(current){

      const node=current

      result.unshift(node.title)

      current=node.parentId
        ?state.menus.find(
            m=>m.id===node.parentId,
          )
        :undefined

    }

    return result.join(" / ")

  }

  function highlightHtml(value:string){

    if(!search.trim()){

      return value

    }

    const escaped=

      search.replace(

        /[-/\\^$*+?.()|[\]{}]/g,

        "\\$&",

      )

    return value.replace(

      new RegExp(

        "("+escaped+")",

        "ig",

      ),

      "<mark>$1</mark>",

    )

  }

  const filteredTreeMenus=

    visibleMenus.filter(menu=>{

      switch(quickFilter){

        case "root":

          return menu.parentId===null

        case "parent":

          return state.menus.some(

            m=>m.parentId===menu.id,

          )

        case "leaf":

          return !state.menus.some(

            m=>m.parentId===menu.id,

          )

        default:

          return true

      }

    })

  async function normalizeOrder(){

    const sorted=[

      ...state.menus,

    ].sort(

      (a,b)=>{

        if(a.parentId==b.parentId){

          return a.order-b.order

        }

        return String(a.parentId)

          .localeCompare(

            String(b.parentId),

          )

      }

    )

    let order=1

    for(const menu of sorted){

      await store.update({

        ...menu,

        order:order++,

      })

    }

    await reload()

  }

  function orphanMenus(){

    return state.menus.filter(menu=>

      menu.parentId!==null &&

      !state.menus.some(

        parent=>parent.id===menu.parentId,

      )

    )

  }

  function deepestLevel(){

    let level=0

    for(const row of visibleMenus){

      level=Math.max(

        level,

        row.depth??0,

      )

    }

    return level

  }

  function canMoveMenu(

    menuId:string,

    parentId:string|null,

  ){

    if(parentId===null){

      return true

    }

    if(menuId===parentId){

      return false

    }

    const descendants=

      subtreeIds(menuId)

    return !descendants.includes(parentId)

  }

  const treeIntegrity={

    total:state.menus.length,

    roots:state.menus.filter(

      menu=>menu.parentId===null,

    ).length,

    orphan:orphanMenus().length,

    deepest:deepestLevel(),

  }

  const treeCache=useMemo(()=>{

    const byId=new Map()

    const children=new Map()

    const parent=new Map()

    for(const menu of state.menus){

      byId.set(menu.id,menu)

      parent.set(menu.id,menu.parentId)

      if(!children.has(menu.parentId)){

        children.set(menu.parentId,[])

      }

      children.get(menu.parentId).push(menu)

    }

    return{

      byId,

      parent,

      children,

    }

  },[state])

  function branchCount(id:string){

    const list=

      treeCache.children.get(id)

      ??[]

    let total=list.length

    for(const menu of list){

      total+=branchCount(menu.id)

    }

    return total

  }

  function expandBranchRecursive(id:string){

    setExpanded(prev=>{

      const next=new Set(prev)

      function walk(current:string){

        next.add(current)

        for(const child of treeCache.children.get(current)??[]){

          walk(child.id)

        }

      }

      walk(id)

      return next

    })

  }

  function collapseBranchRecursive(id:string){

    setExpanded(prev=>{

      const next=new Set(prev)

      function walk(current:string){

        next.delete(current)

        for(const child of treeCache.children.get(current)??[]){

          walk(child.id)

        }

      }

      walk(id)

      return next

    })

  }

  async function duplicateTree(rootId:string){

    const mapping=new Map()

    const nodes=subtreeIds(rootId)

      .map(id=>treeCache.byId.get(id))

      .filter(Boolean)

    for(const menu of nodes){

      const newId=

        menu.id+

        "_copy_"+

        Date.now()+

        "_"+

        Math.random().toString(36).slice(2,6)

      mapping.set(menu.id,newId)
    }

    for(const menu of nodes){

      await store.create({

        ...menu,

        id:mapping.get(menu.id),

        parentId:

          menu.parentId

          ?mapping.get(menu.parentId)??menu.parentId

          :null,

      })

    }

    await reload()

  }

  async function bulkMoveParent(parentId:string|null){

    for(const id of selectedMenus){

      const menu=

        treeCache.byId.get(id)

      if(!menu)continue

      if(!canMoveMenu(id,parentId)){

        continue

      }

      await store.update({

        ...menu,

        parentId,

      })

    }

    await reload()

  }

  const visibleStatistics=useMemo(()=>({

    visible:visibleMenus.length,

    selected:selectedMenus.size,

    favorite:favoriteMenus.size,

    expanded:expanded.size,

  }),[
    visibleMenus,
    selectedMenus,
    favoriteMenus,
    expanded,
  ])

  useEffect(()=>{

    function beforeUnload(e:BeforeUnloadEvent){

      if(!dirty){

        return

      }

      e.preventDefault()

      e.returnValue=""

    }

    window.addEventListener(

      "beforeunload",

      beforeUnload,

    )

    return()=>window.removeEventListener(

      "beforeunload",

      beforeUnload,

    )

  },[dirty])

  function duplicateIds(){

    const seen=new Set<string>()

    const duplicate=new Set<string>()

    for(const menu of state.menus){

      if(seen.has(menu.id)){

        duplicate.add(menu.id)

      }

      seen.add(menu.id)

    }

    return [...duplicate]

  }

  function missingParents(){

    return state.menus.filter(menu=>

      menu.parentId!==null &&

      !state.menus.some(

        parent=>parent.id===menu.parentId,

      )

    )

  }

  function emptyBranches(){

    return state.menus.filter(menu=>

      state.menus.some(

        child=>child.parentId===menu.id,

      )===false &&

      menu.parentId===null

    )

  }

  function recursiveChildCount(id:string){

    let total=0

    for(const menu of state.menus){

      if(menu.parentId===id){

        total++

        total+=recursiveChildCount(menu.id)

      }

    }

    return total

  }

  async function normalizeChildren(parentId:string|null){

    const children=

      state.menus

      .filter(

        menu=>menu.parentId===parentId,

      )

      .sort(

        (a,b)=>a.order-b.order,

      )

    let order=1

    for(const menu of children){

      await store.update({

        ...menu,

        order,

      })

      order++

    }

  }

  async function batchRename(prefix:string){

    for(const id of selectedMenus){

      const menu=

        state.menus.find(

          item=>item.id===id,

        )

      if(!menu)continue

      await store.update({

        ...menu,

        title:

          prefix+

          menu.title,

      })

    }

    await reload()

  }

  async function batchReorder(){

    await normalizeOrder()

  }

  const treeHealth=useMemo(()=>({

    total:state.menus.length,

    duplicate:duplicateIds().length,

    orphan:missingParents().length,

    root:state.menus.filter(

      menu=>menu.parentId===null,

    ).length,

    deepest:deepestLevel(),

  }),[state])

  function toggleColumn(column:string){

    setHiddenColumns(prev=>{

      const next=new Set(prev)

      next.has(column)

      ?next.delete(column)

      :next.add(column)

      return next

    })

  }

  function visibleColumn(column:string){

    return !hiddenColumns.has(column)

  }

  useEffect(()=>{

    localStorage.setItem(

      "menu-hidden-columns",

      JSON.stringify(

        [...hiddenColumns],

      ),

    )

  },[hiddenColumns])

  useEffect(()=>{

    const raw=

      localStorage.getItem(

        "menu-hidden-columns",

      )

    if(raw){

      setHiddenColumns(

        new Set(

          JSON.parse(raw),

        ),

      )

    }

  },[])

  useEffect(()=>{

    if(!autoRefresh){

      return

    }

    const timer=

      window.setInterval(()=>{

        void reload()

      },refreshSeconds*1000)

    return()=>{

      window.clearInterval(timer)

    }

  },[
    autoRefresh,
    refreshSeconds,
  ])

  const quickActions=[

    "Create",

    "Duplicate",

    "Move",

    "Rename",

    "Delete",

    "Export",

    "Import",

    "Expand",

    "Collapse",

    "Refresh",

  ]

  const treeRenderCache=useMemo(()=>{

    const map=new Map()

    for(const row of visibleMenus){

      map.set(row.id,row)

    }

    return map

  },[visibleMenus])

  async function moveSelectedMenus(

    parentId:string|null,

  ){

    for(const id of selectedMenus){

      if(!canMoveMenu(id,parentId)){

        continue

      }

      const menu=

        state.menus.find(

          m=>m.id===id,

        )

      if(!menu)continue

      await store.update({

        ...menu,

        parentId,

      })

    }

    await reload()

  }

  async function duplicateSelectedMenus(){

    for(const id of selectedMenus){

      const menu=

        state.menus.find(

          m=>m.id===id,

        )

      if(!menu)continue

      await duplicateMenu(menu)

    }

  }

  useEffect(()=>{

    const observer=

      new ResizeObserver(()=>{

        setIsMobile(

          window.innerWidth<768,

        )

      })

    observer.observe(

      document.body,

    )

    return()=>observer.disconnect()

  },[])

  useEffect(()=>{

    sessionStorage.setItem(

      "menu-scroll-top",

      String(scrollTop),

    )

  },[scrollTop])

  useEffect(()=>{

    const value=

      Number(

        sessionStorage.getItem(

          "menu-scroll-top",

        ),

      )

    if(value){

      setScrollTop(value)

    }

  },[])

  function toggleBookmark(id:string){

    setMenuBookmarks(prev=>{

      const next=new Set(prev)

      next.has(id)
      ?next.delete(id)
      :next.add(id)

      return next

    })

  }

  function setMenuTagColor(

    id:string,

    color:string,

  ){

    setMenuColor(prev=>({

      ...prev,

      [id]:color,

    }))

  }

  function increaseUsage(id:string){

    setUsageCounter(prev=>({

      ...prev,

      [id]:(prev[id]??0)+1,

    }))

  }

  function saveCurrentView(){

    localStorage.setItem(

      "menu-view",

      JSON.stringify({

        search,

        statusFilter,

        page,

        pageSize,

        expanded:[...expanded],

      }),

    )

  }

  function restoreCurrentView(){

    const raw=

      localStorage.getItem(

        "menu-view",

      )

    if(!raw)return

    const view=

      JSON.parse(raw)

    setSearch(view.search)

    setPage(view.page)

    setPageSize(view.pageSize)

    setExpanded(

      new Set(view.expanded),

    )

  }

  function expandFavorites(){

    setExpanded(

      new Set(

        [...favoriteMenus],

      ),

    )

  }

  function collapseNonFavorite(){

    setExpanded(prev=>

      new Set(

        [...prev].filter(

          id=>favoriteMenus.has(id),

        ),

      ),

    )

  }

  const treeMetricsCache=useMemo(()=>({

    total:state.menus.length,

    visible:visibleMenus.length,

    selected:selectedMenus.size,

    favorites:favoriteMenus.size,

    bookmarks:menuBookmarks.size,

  }),[
    state,
    visibleMenus,
    selectedMenus,
    favoriteMenus,
    menuBookmarks,
  ])

  function getMenuTitle(id:string){

    return (

      state.menus.find(

        m=>m.id===id,

      )?.title

      ?? "-"

    )

  }

useEffect(()=>{

    const handler=(e:KeyboardEvent)=>{

        if(e.key==="Escape"){

            setDragState({
                source:null,
                target:null,
            })

        }

    }

    window.addEventListener(
        "keydown",
        handler,
    )

    return()=>window.removeEventListener(
        "keydown",
        handler,
    )

},[])

  return (
    <section
data-menu-page="true"
className="mx-auto max-w-7xl space-y-6">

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

      <div className="rounded-lg border border-border bg-background p-4 shadow-sm">

        <div className="flex flex-col gap-3 md:flex-row md:items-center">

          <div className="relative flex-1">

            <span className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground">
              🔍
            </span>

            <input
              ref={inputRef}
              type="search"
              value={search}
              onChange={(e)=>{
                setSearch(e.target.value)
                setPage(1)
              }}
              placeholder="Search menu, path, atau ID..."
              className="w-full rounded-md border border-border bg-background py-2 pl-9 pr-3 text-sm text-foreground outline-none transition-colors placeholder:text-muted-foreground focus:ring-2 focus:ring-ring"
            />

          </div>

          <div className="flex items-center gap-2">

            <label
              htmlFor="menu-status-filter"
              className="whitespace-nowrap text-sm text-muted-foreground"
            >
              Status
            </label>

            <select
              id="menu-status-filter"
              value={statusFilter}
              onChange={(e)=>{
                setStatusFilter(
                  e.target.value as "all"|"enabled"|"disabled"
                )
                setPage(1)
              }}
              className="rounded-md border border-border bg-background px-3 py-2 text-sm text-foreground outline-none transition-colors focus:ring-2 focus:ring-ring"
            >

              <option value="all">
                All
              </option>

              <option value="enabled">
                Enabled
              </option>

              <option value="disabled">
                Disabled
              </option>

            </select>

            {(search || statusFilter!=="all") && (

              <button
                type="button"
                onClick={()=>{
                  setSearch("")
                  setStatusFilter("all")
                  setPage(1)
                  inputRef.current?.focus()
                }}
                className="shrink-0 rounded-md border border-border bg-background px-3 py-2 text-sm text-foreground transition-colors hover:bg-muted"
              >
                Clear
              </button>

            )}

          </div>

        </div>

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

    


      <div className="mt-6 rounded-lg border bg-white dark:bg-card p-6 shadow-sm">

        <div className="mb-4 flex items-center justify-between">


          <div className="mb-4 flex justify-end gap-2">

            <button
              type="button"
              className="rounded-md border border-border bg-background px-4 py-2 text-sm hover:bg-muted"
              onClick={()=>{
                setImportError("")
                setImportRows([])
                setImportModalOpen(true)
              }}
            >
              ↑ Import CSV
            </button>

            <button
              type="button"
              className="rounded-md bg-primary px-4 py-2 text-sm text-primary-foreground hover:opacity-90"
              onClick={openCreateMenu}
            >
              + Add Menu
            </button>

          </div>

          <h2 className="text-lg font-semibold">
            Menu Tree
          </h2>

          <div className="text-sm text-gray-500 dark:text-muted-foreground">
            Showing {visibleMenus.length} menu(s)
          </div>

        </div>

        
<div
className="mb-3 rounded border-2 border-dashed p-3 text-center text-sm text-gray-500 dark:text-muted-foreground"
onDragOver={(e)=>e.preventDefault()}
onDrop={async()=>{

    if(!dragState.source)return

    await moveRoot(
        dragState.source,
    )

    setToast({
        type:"success",
        message:"Moved to root",
    })

}}
>
Drop Here To ROOT
</div>

<div className="overflow-x-hidden">

          <table className="min-w-[900px] w-full border-collapse">

            <thead>

              <tr className="border-b bg-gray-50 dark:bg-muted/70">

                
<th className="px-3 py-2 w-10">

<input
type="checkbox"
checked={
visibleMenus.length>0 &&
selectedMenus.size===visibleMenus.length
}
onChange={(e)=>{

if(e.target.checked){

setSelectedMenus(
new Set(
visibleMenus.map(
m=>m.id,
),
),
)

}else{

setSelectedMenus(
new Set(),
)

}

}}
/>

</th>

<th className="px-3 py-2 text-left">Menu</th>

                <th className="px-3 py-2 text-left">Path</th>
                <th className="w-[8%] px-3 py-2 text-center">Order</th>
                <th className="relative z-30 w-[10%] bg-background px-3 py-2 text-center">Status</th>
                <th className="sticky right-0 z-20 w-[280px] min-w-[280px] bg-background px-2 py-2 text-center">Action</th>

              </tr>

            </thead>

            <tbody>

              {visibleMenus.length===0 && (

                <tr>

                  <td
                    colSpan={4}
                    className="py-8 text-center text-gray-500 dark:text-muted-foreground"
                  >
                    No menu found.
                  </td>

                </tr>

              )}

              {visibleMenus.map(menu=>(

                <tr
                  data-menu-id={menu.id}
                  key={menu.id}
                  draggable
                  onDragStart={()=>
                    setDragState({
                      source:menu.id,
                      target:null,
                    })
                  }
                  onDragEnter={()=>
                    setDragState(prev=>({
                      ...prev,
                      target:menu.id,
                    }))
                  }
                  onDragOver={(e)=>{
                    e.preventDefault()
                  }}
                  onDrop={async(e)=>{
                    e.preventDefault()

                    if(
                      !dragState.source ||
                      dragState.source===menu.id
                    ){
                      return
                    }

                    if(
                      !canMoveMenu(
                        dragState.source,
                        menu.id,
                      )
                    ){
                      setToast({
                        type:"error",
                        message:"Invalid target.",
                      })
                      return
                    }

                    await moveSubtree(
                      dragState.source,
                      menu.id,
                    )

                    setExpanded(prev=>{
                      const next=new Set(prev)
                      next.add(menu.id)
                      return next
                    })

                    setToast({
                      type:"success",
                      message:"Menu moved.",
                    })

                    setDragState({
                      source:null,
                      target:null,
                    })
                  }}

                  onDragEnd={()=>
                    setDragState({
                      source:null,
                      target:null,
                    })
                  }
                  data-drop-position={dropPosition}

className={
                    recentMenu===menu.id
                    ? "border-b bg-yellow-100 hover:bg-yellow-200"
                    : dragState.target===menu.id
                ? "border-b bg-blue-50 ring-2 ring-blue-300"
                : "border-b hover:bg-gray-50 dark:bg-muted"
                  }
                >

                  
<td className="px-3 py-2 align-middle whitespace-nowrap">

<span
className="mr-2 cursor-grab select-none text-gray-400 dark:text-muted-foreground"
title="Drag Menu"
>
☰
</span>

<button
className="mr-2"
onClick={()=>{

const next=new Set(favoriteMenus)

if(next.has(menu.id)){

next.delete(menu.id)

}else{

next.add(menu.id)

}

setFavoriteMenus(next)

}}

>

{favoriteMenus.has(menu.id)
?"⭐"
:"☆"}

</button>

<input
type="checkbox"
checked={
selectedMenus.has(menu.id)
}
onChange={(e)=>{

const next=new Set(
selectedMenus,
)

if(e.target.checked){

next.add(menu.id)

}else{

next.delete(menu.id)

}

setSelectedMenus(next)

}}
/>

</td>

<td className="px-3 py-2 align-middle">


                    <div
                      className="whitespace-nowrap"
                      style={{
                        paddingLeft:
                          (menu.depth*36)+8,
                      }}
                    >

                      {menu.children.length>0&&(

                        <button
                          className="mr-2 inline-flex h-6 w-6 items-center justify-center rounded border text-xs"
                          onClick={()=>
                            toggleExpand(menu.id)
                          }
                        >

                          {expanded.has(menu.id)
                            ? "-"
                            : "+"}

                        </button>

                      )}

                      {menu.title}

                      <span
                        className="ml-2 rounded bg-slate-100 px-2 py-0.5 text-[10px] text-slate-600"
                      >
                        {
                          state.menus.filter(
                            m=>m.parentId===menu.id,
                          ).length
                        }
                      </span>

                      <span
                        className={
                          menu.parentId===null
                          ? "ml-2 rounded bg-blue-100 px-2 py-0.5 text-[10px] text-blue-700"
                          : "ml-2 rounded bg-gray-100 px-2 py-0.5 text-[10px] text-gray-700 dark:text-foreground"
                        }
                      >
                        {
                          menu.parentId===null
                          ? "ROOT"
                          : "SUB"
                        }
                      </span>

                    </div>

                  </td>

                  <td className="px-3 py-2 align-middle">

                    <span className="whitespace-nowrap">{menu.path}</span>

                  </td>

                  <td className="px-3 py-2 text-center">

                    {menu.order}

                  </td>

                  <td className="px-3 py-2 text-center">

                    {menu.enabled
                      ? (
                        <span className="rounded bg-green-100 px-2 py-1 text-xs text-green-700">
                          Enabled
                        </span>
                      )
                      : (
                        <span className="rounded bg-red-100 px-2 py-1 text-xs text-red-700">
                          Disabled
                        </span>
                      )}

                  </td>

                  <td className="px-3 py-2 align-middle">

                    <div className="flex items-center justify-center gap-1 whitespace-nowrap">

                      <button
                        className="shrink-0 rounded border px-1.5 py-1 text-[11px] transition-colors hover:bg-muted"
                        onClick={()=>{
                          openEditMenu(menu)

                          setUsageCounter(prev=>({
                            ...prev,
                            [menu.id]:
                              (prev[menu.id]??0)+1,
                          }))

                          setRecentAccess(prev=>[
                            menu.id,
                            ...prev.filter(
                              id=>id!==menu.id,
                            ),
                          ].slice(0,10))

                          setActivity(prev=>[
                            "Edit : "+menu.title,
                            ...prev,
                          ].slice(0,20))
                        }}
                        title="Edit Menu"
                      >
                        Edit
                      </button>

                      <button
                        className="shrink-0 rounded border px-1.5 py-1 text-[11px] transition-colors hover:bg-muted"
                        onClick={()=>void duplicateMenu(menu)}
                        title="Duplicate Menu"
                      >
                        Dup
                      </button>

                      <button
                        className="shrink-0 rounded border px-1.5 py-1 text-[11px] transition-colors hover:bg-muted"
                        onClick={()=>void copyPath(menu)}
                        title="Copy Path"
                      >
                        Copy
                      </button>

                      <button
                        className="rounded border border-red-500 px-2 py-1 text-xs text-red-600"
                        onClick={()=>{

                          if(confirm(
                            "Delete '"+menu.title+"' ?"
                          )){
                            void deleteRecursive(menu.id)
                          }

                        }}
                        title="Delete Menu"
                      >
                        Del
                      </button>

                      <button
                        className="shrink-0 rounded border px-1.5 py-1 text-[11px] transition-colors hover:bg-muted"
                        title="Move Up"
                        onClick={()=>void moveUp(menu)}
                      >
                        ↑
                      </button>

                      <button
                        className="shrink-0 rounded border px-1.5 py-1 text-[11px] transition-colors hover:bg-muted"
                        title="Move Down"
                        onClick={()=>void moveDown(menu)}
                      >
                        ↓
                      </button>

                    </div>

                  </td>

                </tr>

              ))}

            </tbody>

          
        </table>

        <div className="mt-4 flex flex-wrap items-center gap-2">

          <span className="text-sm text-gray-500 dark:text-muted-foreground">

            Visible :

            <strong className="ml-1">
              {visibleMenus.length}
            </strong>

          </span>

          <span className="text-sm text-gray-500 dark:text-muted-foreground">

            Expanded :

            <strong className="ml-1">
              {expanded.size}
            </strong>

          </span>

          <span className="text-sm text-gray-500 dark:text-muted-foreground">

            Selected :

            <strong className="ml-1">
              {selectedMenus.size}
            </strong>

          </span>

          <button
            className="rounded-md border border-border bg-background px-3 py-2 text-foreground placeholder:text-muted-foreground outline-none transition-colors focus:ring-2 focus:ring-ring"
            onClick={()=>
              setSelectedMenus(
                new Set(),
              )
            }
          >
            Clear
          </button>

          <button
            className="rounded-md border border-border bg-background px-3 py-2 text-foreground placeholder:text-muted-foreground outline-none transition-colors focus:ring-2 focus:ring-ring"
            onClick={expandAll}
          >
            Expand All
          </button>

          <button
            className="rounded-md border border-border bg-background px-3 py-2 text-foreground placeholder:text-muted-foreground outline-none transition-colors focus:ring-2 focus:ring-ring"
            onClick={collapseAll}
          >
            Collapse All
          </button>

        </div>


        </div>

      </div>



      <div className="mt-6 rounded-lg border bg-white dark:bg-card p-4 shadow-sm">

        <div className="flex flex-wrap items-center justify-between gap-4">

          <div className="text-sm text-gray-500 dark:text-muted-foreground">

            Total Menu :
            <strong className="ml-1">
              {filteredMenus.length}
            </strong>

          </div>

          <div className="flex items-center gap-3">

            <span className="text-sm">
              Page Size
            </span>

            <select
              value={pageSize}
              onChange={(e)=>{
                setPageSize(
                  Number(e.target.value),
                )
                setPage(1)
              }}
              className="rounded-md border border-border bg-background px-2.5 py-1.5 text-foreground transition-colors hover:bg-muted"
            >

              {[10,20,50,100].map(size=>(
                <option
                  key={size}
                  value={size}
                >
                  {size}
                </option>
              ))}

            </select>

            <button
              className="rounded-md border border-border bg-background px-3 py-2 text-foreground placeholder:text-muted-foreground outline-none transition-colors focus:ring-2 focus:ring-ring"
              disabled={page<=1}
              onClick={()=>
                setPage(
                  Math.max(
                    1,
                    page-1,
                  ),
                )
              }
            >
              Previous
            </button>

            <span className="text-sm">

              Page

              <strong className="mx-1">
                {page}
              </strong>

            </span>

            <button
              className="rounded-md border border-border bg-background px-3 py-2 text-foreground placeholder:text-muted-foreground outline-none transition-colors focus:ring-2 focus:ring-ring"
              disabled={
                page*pageSize>=filteredMenus.length
              }
              onClick={()=>
                setPage(
                  page+1,
                )
              }
            >
              Next
            </button>

          </div>

        </div>

        <div className="mt-4 border-t pt-4 text-sm text-gray-500 dark:text-muted-foreground">

          Showing

          <strong className="mx-1">

            {visibleMenus.length}

          </strong>

          visible menu(s)

          •

          Selected

          <strong className="mx-1">

            {selectedMenus.size}

          </strong>

          •

          Expanded

          <strong className="mx-1">

            {expanded.size}

          </strong>

        </div>

      </div>



      <div className="mt-6 grid grid-cols-2 gap-4">

        <div className="rounded-lg border bg-white dark:bg-card p-4 shadow-sm">

          <h3 className="mb-3 font-semibold">
            Recent Activity
          </h3>

          <div className="space-y-2 text-sm">

            {activity.length===0 ? (

              <div className="text-gray-400 dark:text-muted-foreground">
                No activity
              </div>

            ) : (

              activity.map((item,index)=>(
                <div key={index}>
                  • {item}
                </div>
              ))

            )}

          </div>

        </div>

        <div className="rounded-lg border bg-white dark:bg-card p-4 shadow-sm">

          <h3 className="mb-3 font-semibold">
            Recently Accessed
          </h3>

          <div className="space-y-2 text-sm">

            {recentAccess.length===0 ? (

              <div className="text-gray-400 dark:text-muted-foreground">
                No recent menu
              </div>

            ) : (

              recentAccess.map(id=>(
                <div key={id}>
                  • {state.menus.find(
                      m=>m.id===id,
                    )?.title ?? id}
                </div>
              ))

            )}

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


      {menuModalOpen && (

        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4"
          onMouseDown={(e)=>{
            if(e.target===e.currentTarget){
              closeMenuModal()
            }
          }}
        >

          <div className="max-h-[90vh] w-full max-w-xl overflow-y-auto rounded-xl border border-border bg-background p-6 shadow-2xl">

            <div className="mb-5 flex items-center justify-between">

              <div>

                <h2 className="text-lg font-semibold">
                  {editingId ? "Edit Menu" : "Add Menu"}
                </h2>

                <p className="text-sm text-muted-foreground">
                  {editingId
                    ? "Ubah konfigurasi menu."
                    : "Tambahkan menu baru."}
                </p>

              </div>

              <button
                type="button"
                className="rounded-md px-2 py-1 text-xl hover:bg-muted"
                onClick={closeMenuModal}
              >
                ×
              </button>

            </div>

            <div className="grid gap-4">

              <div>

                <label className="mb-1 block text-sm">
                  Code
                </label>

                <input
                  disabled={Boolean(editingId)}
                  className="w-full rounded-md border border-border bg-background px-3 py-2 outline-none focus:ring-2 focus:ring-ring disabled:opacity-50"
                  value={form.id}
                  onChange={(e)=>
                    setForm({
                      ...form,
                      id:e.target.value,
                    })
                  }
                />

              </div>

              <div>

                <label className="mb-1 block text-sm">
                  Title
                </label>

                <input
                  className="w-full rounded-md border border-border bg-background px-3 py-2 outline-none focus:ring-2 focus:ring-ring"
                  value={form.title}
                  onChange={(e)=>
                    setForm({
                      ...form,
                      title:e.target.value,
                    })
                  }
                />

              </div>

              <div>

                <label className="mb-1 block text-sm">
                  Path
                </label>

                <input
                  className="w-full rounded-md border border-border bg-background px-3 py-2 outline-none focus:ring-2 focus:ring-ring"
                  value={form.path}
                  onChange={(e)=>
                    setForm({
                      ...form,
                      path:e.target.value,
                    })
                  }
                />

              </div>

              <div>

                <label className="mb-1 block text-sm">
                  Icon
                </label>

                <IconPicker
                  value={form.icon}
                  onChange={(icon)=>
                    setForm({
                      ...form,
                      icon,
                    })
                  }
                />

              </div>

              <div>

                <label className="mb-1 block text-sm">
                  Parent
                </label>

                <select
                  className="w-full rounded-md border border-border bg-background px-3 py-2 outline-none focus:ring-2 focus:ring-ring"
                  value={form.parentId ?? ""}
                  onChange={(e)=>
                    setForm({
                      ...form,
                      parentId:e.target.value || null,
                    })
                  }
                >

                  <option value="">
                    Root
                  </option>

                  {parentOptions.map(parent=>(
                    <option
                      key={parent.id}
                      value={parent.id}
                    >
                      {parent.label}
                    </option>
                  ))}

                </select>

              </div>

              <div>

                
                <div>

                  <label className="mb-1 block text-sm">
                    Component
                  </label>

                  <select
                    className="w-full rounded-md border border-border bg-background px-3 py-2 outline-none focus:ring-2 focus:ring-ring"
                    value={form.component ?? ""}
                    onChange={(e)=>
                      setForm({
                        ...form,
                        component:
                          e.target.value || null,
                      })
                    }
                  >
                    <option value="">
                      Generic
                    </option>
                    <option value="Dashboard">
                      Dashboard
                    </option>
                    <option value="Sales">
                      Sales
                    </option>
                    <option value="Purchase">
                      Purchase
                    </option>
                    <option value="Inventory">
                      Inventory
                    </option>
                    <option value="CRM">
                      CRM
                    </option>
                    <option value="Finance">
                      Finance
                    </option>
                    <option value="Accounting">
                      Accounting
                    </option>
                    <option value="HRM">
                      HRM
                    </option>
                    <option value="Manufacturing">
                      Manufacturing
                    </option>
                    <option value="POS">
                      POS
                    </option>
                    <option value="Report">
                      Report
                    </option>
                    <option value="Settings">
                      Settings
                    </option>
                  </select>

                </div>

<label className="mb-1 block text-sm">
                  Order
                </label>

                <input
                  type="number"
                  min="0"
                  className="w-full rounded-md border border-border bg-background px-3 py-2 outline-none focus:ring-2 focus:ring-ring"
                  value={form.order}
                  onChange={(e)=>
                    setForm({
                      ...form,
                      order:Number(e.target.value) || 0,
                    })
                  }
                />

              </div>

              <label className="flex items-center gap-2 text-sm">

                <input
                  type="checkbox"
                  checked={form.enabled}
                  onChange={(e)=>
                    setForm({
                      ...form,
                      enabled:e.target.checked,
                    })
                  }
                />

                Enabled

              </label>

            </div>

            <div className="mt-6 flex justify-end gap-2">

              <button
                type="button"
                className="rounded-md border border-border px-4 py-2 hover:bg-muted"
                onClick={closeMenuModal}
              >
                Cancel
              </button>

              <button
                type="button"
                disabled={
                  saving ||
                  !form.id.trim() ||
                  !form.title.trim()
                }
                className="rounded-md bg-primary px-4 py-2 text-primary-foreground disabled:opacity-50"
                onClick={()=>void submit()}
              >
                {saving
                  ? "Saving..."
                  : editingId
                    ? "Update"
                    : "Create"}
              </button>

            </div>

          </div>

        </div>

      )}



      {importModalOpen && (

        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4"
          onMouseDown={(e)=>{
            if(e.target===e.currentTarget){
              setImportModalOpen(false)
            }
          }}
        >

          <div className="max-h-[90vh] w-full max-w-5xl overflow-y-auto rounded-xl border border-border bg-background p-6 shadow-2xl">

            <div className="mb-5 flex items-center justify-between">

              <div>

                <h2 className="text-lg font-semibold">
                  Import Menu
                </h2>

                <p className="text-sm text-muted-foreground">
                  Upload CSV untuk menambahkan atau memperbarui banyak menu.
                </p>

              </div>

              <button
                type="button"
                className="rounded-md px-2 py-1 text-xl hover:bg-muted"
                onClick={()=>{
                  setImportModalOpen(false)
                  setImportRows([])
                  setImportError("")
                }}
              >
                ×
              </button>

            </div>

            <div className="rounded-xl border-2 border-dashed border-border p-8 text-center">

              <div className="mb-3 text-3xl">
                ↑
              </div>

              <p className="font-medium">
                Pilih file CSV
              </p>

              <p className="mt-1 text-sm text-muted-foreground">
                Format:
                code,title,path,parent,order,enabled
              </p>

              <input
                type="file"
                accept=".csv,text/csv"
                className="mx-auto mt-5 block max-w-full text-sm"
                onChange={(e)=>{

                  const file=e.target.files?.[0]

                  if(file){
                    void handleImportFile(file)
                  }

                }}
              />

            </div>

            {importError && (

              <div className="mt-4 rounded-md border border-red-300 bg-red-50 p-3 text-sm text-red-700 dark:border-red-900 dark:bg-red-950/30 dark:text-red-300">

                {importError}

              </div>

            )}

            {importRows.length>0 && (

              <div className="mt-5">

                <div className="mb-3 flex items-center justify-between">

                  <h3 className="font-medium">
                    Preview
                  </h3>

                  <span className="rounded-full bg-muted px-3 py-1 text-xs">
                    {importRows.length} menu
                  </span>

                </div>

                <div className="max-h-80 overflow-auto rounded-lg border border-border">

                  <table className="min-w-full text-sm">

                    <thead className="sticky top-0 bg-muted">

                      <tr>

                        <th className="px-3 py-2 text-left">
                          Code
                        </th>

                        <th className="px-3 py-2 text-left">
                          Title
                        </th>

                        <th className="px-3 py-2 text-left">
                          Path
                        </th>

                        <th className="px-3 py-2 text-left">
                          Parent
                        </th>

                        <th className="px-3 py-2 text-center">
                          Order
                        </th>

                        <th className="px-3 py-2 text-center">
                          Status
                        </th>

                      </tr>

                    </thead>

                    <tbody>

                      {importRows.map(row=>{

                        const existing=state.menus.some(
                          menu=>menu.id===row.id
                        )

                        return (

                          <tr
                            key={row.id}
                            className="border-t border-border"
                          >

                            <td className="px-3 py-2">
                              {row.id}
                            </td>

                            <td className="px-3 py-2 font-medium">
                              {row.title}
                            </td>

                            <td className="px-3 py-2">
                              {row.path || "—"}
                            </td>

                            <td className="px-3 py-2">
                              {row.parentId || "Root"}
                            </td>

                            <td className="px-3 py-2 text-center">
                              {row.order}
                            </td>

                            <td className="px-3 py-2 text-center">

                              {existing
                                ? "Update"
                                : "New"}

                            </td>

                          </tr>

                        )

                      })}

                    </tbody>

                  </table>

                </div>

              </div>

            )}

            <div className="mt-6 flex justify-end gap-2">

              <button
                type="button"
                className="rounded-md border border-border px-4 py-2 hover:bg-muted"
                onClick={()=>{
                  setImportModalOpen(false)
                  setImportRows([])
                  setImportError("")
                }}
              >
                Cancel
              </button>

              <button
                type="button"
                disabled={
                  importing ||
                  importRows.length===0
                }
                className="rounded-md bg-primary px-4 py-2 text-primary-foreground disabled:cursor-not-allowed disabled:opacity-50"
                onClick={()=>void importMenus()}
              >

                {importing
                  ? "Importing..."
                  : `Import ${importRows.length || ""}`}

              </button>

            </div>

          </div>

        </div>

      )}


</section>

  )

}

