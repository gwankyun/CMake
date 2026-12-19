cmake_language
--------------

.. versionadded:: 3.18

通过命令调用元操作。

概要
^^^^^^^^

.. parsed-literal::

  cmake_language(`CALL`_ <command> [<arg>...])
  cmake_language(`EVAL`_ CODE <code>...)
  cmake_language(`DEFER`_ <options>... CALL <command> [<arg>...])
  cmake_language(`SET_DEPENDENCY_PROVIDER`_ <command> SUPPORTED_METHODS <methods>...)
  cmake_language(`GET_MESSAGE_LOG_LEVEL`_ <out-var>)
  cmake_language(`EXIT`_ <exit-code>)
  cmake_language(`TRACE`_ <boolean> ...)
  cmake_language(`PRINT_TARGETS`_ <filter>...)
  cmake_language(`PRINT_VARIABLES`_
                 [{ ALL [<filter>...] | NAMED <vars>... }])
  cmake_language(PRINT_PROPERTIES
                 `TARGETS <PRINT_PROPERTIES-TARGETS_>`__ <targets>...
                 <options>...
                 [{ ALL [<filter>...] | NAMED <properties>... }])
  cmake_language(PRINT_PROPERTIES
                 { `SOURCES <PRINT_PROPERTIES-SOURCES_>`__       <sources>... |
                   `DIRECTORIES <PRINT_PROPERTIES-DIRECTORIES_>`__   <dirs>...    |
                   `TESTS <PRINT_PROPERTIES-TESTS_>`__         <tests>...   |
                   `CACHE_ENTRIES <PRINT_PROPERTIES-CACHE_ENTRIES_>`__ <entries>... }
                 NAMED <properties>...)

引言
^^^^^^^^^^^^

此命令会对内置的 CMake 命令，或通过 :command:`macro`、 :command:`function`
命令创建的命令调用元操作。

``cmake_language`` 不会引入新的变量作用域或策略作用域。

调用命令
^^^^^^^^^^^^^^^^

.. signature::
  cmake_language(CALL <command> [<arg>...])

  以给定参数（若有）调用指定的 ``<command>``。例如，以下代码：

  .. code-block:: cmake

    set(message_command "message")
    cmake_language(CALL ${message_command} STATUS "Hello World!")

  等价于

  .. code-block:: cmake

    message(STATUS "Hello World!")

  .. note::
    为确保代码的一致性，不允许调用以下命令：

    * ``if`` / ``elseif`` / ``else`` / ``endif``
    * ``block`` / ``endblock``
    * ``while`` / ``endwhile``
    * ``foreach`` / ``endforeach``
    * ``function`` / ``endfunction``
    * ``macro`` / ``endmacro``

求值代码
^^^^^^^^^^^^^^^

.. signature::
  cmake_language(EVAL CODE <code>...)
  :target: EVAL

  将 ``<code>...`` 作为 CMake 代码求值。

  例如，以下代码：

  .. code-block:: cmake

    set(A TRUE)
    set(B TRUE)
    set(C TRUE)
    set(condition "(A AND B) OR C")

    cmake_language(EVAL CODE "
      if (${condition})
        message(STATUS TRUE)
      else()
        message(STATUS FALSE)
      endif()"
    )

  等价于

  .. code-block:: cmake

    set(A TRUE)
    set(B TRUE)
    set(C TRUE)
    set(condition "(A AND B) OR C")

    file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/eval.cmake "
      if (${condition})
        message(STATUS TRUE)
      else()
        message(STATUS FALSE)
      endif()"
    )

    include(${CMAKE_CURRENT_BINARY_DIR}/eval.cmake)

延迟调用
^^^^^^^^^^^^^^^

.. versionadded:: 3.19

.. signature::
  cmake_language(DEFER <options>... CALL <command> [<arg>...])

  安排在稍后的时间点，以给定参数（若有）调用指定的 ``<command>``。默认情况下，延迟调用的
  执行效果就如同写在当前目录 ``CMakeLists.txt`` 文件的末尾一样；区别在于，即使发生了
  :command:`return` 调用，它们也会执行。参数中的变量引用会在延迟调用被执行时才求值。

  选项如下：

  ``DIRECTORY <dir>``
    将调用安排在给定目录的末尾执行，而非当前目录。 ``<dir>`` 既可以
    引用源目录，也可以引用其对应的二进制目录。相对路径视为相对于当前源目录。

    给定目录必须是 CMake 已知的——即顶层目录，或由 :command:`add_subdirectory` 添加的
    目录。此外，给定目录必须尚未处理完毕。这意味着它可以是当前目录，或是它的某个祖先目录。

  ``ID <id>``
    为延迟调用指定一个标识。 ``<id>`` 不得为空，且不得以大写字母 ``A-Z`` 开头。只有当
    ``<id>`` 是此前某次调用通过 ``ID_VAR`` 获取 id 时自动生成的，它才允许以下划线（ ``_`` ）
    开头。

  ``ID_VAR <var>``
    指定一个变量，用于存储延迟调用的标识。如果未给出 ``ID <id>``，
    则会生成一个新的标识，且生成的 id 将以下划线（ ``_`` ）开头。

  当前已安排的延迟调用列表可以通过以下方式获取：

  .. code-block:: cmake

    cmake_language(DEFER [DIRECTORY <dir>] GET_CALL_IDS <var>)

  这会在 ``<var>`` 中存储一个由延迟调用 id 组成的
  :ref:`以分号分隔的列表 <CMake Language Lists>`。这些 id 属于调用被延迟到的目录作用域
  （即它们将被执行的作用域），该作用域可以不同于创建它们的作用域。 ``DIRECTORY`` 选项可用
  于指定要获取调用 id 的作用域。若未给出该选项，则返回当前目录作用域的调用 id。

  特定调用的详情可以从其 id 获取：

  .. code-block:: cmake

    cmake_language(DEFER [DIRECTORY <dir>] GET_CALL <id> <var>)

  这会在 ``<var>`` 中存储一个 :ref:`以分号分隔的列表 <CMake Language Lists>`，其中
  第一个元素是将要调用的命令的名称，其余元素是它尚未求值的参数（参数中包含的任何 ``;``
  字符都按字面计入，无法与多个参数区分开来）。如果多个调用以同一个 id 被安排，则获取其中的
  第一个。如果在指定的 ``DIRECTORY`` 作用域（若未给出 ``DIRECTORY`` 选项，则为当前目录
  作用域）中没有以给定 id 安排的调用，则会在变量中存储一个空字符串。

  延迟调用可以按其 id 取消：

  .. code-block:: cmake

    cmake_language(DEFER [DIRECTORY <dir>] CANCEL_CALL <id>...)

  这会取消指定 ``DIRECTORY`` 作用域（若未给出 ``DIRECTORY`` 选项，则为当前目录作用域）
  中与任一给定 id 匹配的所有延迟调用。未知的 id 会被静默忽略。

延迟调用示例
""""""""""""""""""""""

例如，以下代码：

.. code-block:: cmake

  cmake_language(DEFER CALL message "${deferred_message}")
  cmake_language(DEFER ID_VAR id CALL message "Canceled Message")
  cmake_language(DEFER CANCEL_CALL ${id})
  message("Immediate Message")
  set(deferred_message "Deferred Message")

prints

输出如下： ::

  Immediate Message
  Deferred Message

``Canceled Message`` 永远不会被打印，因为它的命令被取消了。 ``deferred_message``
变量引用直到调用点才会被求值，所以它可以在延迟调用被安排之后再设置。

如果要在安排延迟调用时立即求值变量引用，可以用 ``cmake_language(EVAL)`` 把它包裹起来。
不过要注意，参数在延迟调用中会被再次求值；若要避免这一点，可以使用方括号参数。例如：

.. code-block:: cmake

  set(deferred_message "Deferred Message 1")
  set(re_evaluated [[${deferred_message}]])
  cmake_language(EVAL CODE "
    cmake_language(DEFER CALL message [[${deferred_message}]])
    cmake_language(DEFER CALL message \"${re_evaluated}\")
  ")
  message("Immediate Message")
  set(deferred_message "Deferred Message 2")

同样输出如下： ::

  Immediate Message
  Deferred Message 1
  Deferred Message 2

.. _dependency_providers:

依赖提供者
^^^^^^^^^^^^^^^^^^^^

.. versionadded:: 3.24

.. note:: 关于此特性的一篇高层次介绍可以在
          :ref:`使用依赖项指南 <dependency_providers_overview>` 中找到。

.. signature::
  cmake_language(SET_DEPENDENCY_PROVIDER <command>
                 SUPPORTED_METHODS <methods>...)

  当调用 :command:`find_package` 或 :command:`FetchContent_MakeAvailable`
  时，该调用可能被转发给一个依赖提供者，后者随即有机会满足该请求。如果请求属于设置提供者
  时所指定的 ``<methods>`` 之一，CMake 就会以一组随方法而定的参数调用提供者的
  ``<command>``。如果提供者没有满足请求、提供者不支持请求所用的方法，或者没有设置任何提供者，
  则使用内置的 :command:`find_package` 或 :command:`FetchContent_MakeAvailable`
  实现按常规方式满足请求。

  设置提供者时， ``<methods>`` 可以取以下一个或多个值：

  ``FIND_PACKAGE``
    提供者命令接受 :command:`find_package` 请求。

  ``FETCHCONTENT_MAKEAVAILABLE_SERIAL``
    提供者命令接受 :command:`FetchContent_MakeAvailable` 请求。它期望
    每个依赖项逐一送入提供者命令，而不是一次性传入整个列表。

  任一时刻只能设置一个提供者。如果调用 ``cmake_language(SET_DEPENDENCY_PROVIDER)``
  时已经设置了提供者，新的提供者会替换先前设置的那个。指定的 ``<command>`` 在调用
  ``cmake_language(SET_DEPENDENCY_PROVIDER)`` 时必须已经存在。作为
  一种特殊情况，若 ``<command>`` 给出空字符串且不给出任何 ``<methods>``，
  则会丢弃先前设置的任何提供者。

  依赖提供者只能在处理 :variable:`CMAKE_PROJECT_TOP_LEVEL_INCLUDES` 变量所指定的
  文件之一期间设置。因此，依赖提供者只能作为对 :command:`project` 的第一次调用的一部分
  来设置。在该上下文之外调用 ``cmake_language(SET_DEPENDENCY_PROVIDER)`` 将导致错误。

  .. versionadded:: 3.30
    如果依赖提供者还希望在针对整个项目的 :command:`try_compile` 调用中被启用，可以设置
    :prop_gbl:`PROPAGATE_TOP_LEVEL_INCLUDES_TO_TRY_COMPILE` 全局属性。

  .. note::
    选择哪个依赖提供者应当始终由用户掌控。为方便起见，项目可以选择提供一个文件，供用户列在
    他们的 :variable:`CMAKE_PROJECT_TOP_LEVEL_INCLUDES` 变量中，但是否
    使用这样的文件应当始终由用户决定。

提供者命令
"""""""""""""""""

提供者定义一个单独的 ``<command>`` 来接受请求。该命令的名称应当是该提供者专属的，
而不是过于通用、其他提供者也可能使用的名称。这使用户能够在自己的自定义提供者中组合不同的
提供者。推荐的形式是 ``xxx_provide_dependency()``，其中 ``xxx`` 是提供者专属的部分
（例如 ``vcpkg_provide_dependency()``、 ``conan_provide_dependency()``、
``ourcompany_provide_dependency()`` 等）。

.. code-block:: cmake

  xxx_provide_dependency(<method> [<method-specific-args>...])

由于某些方法期望在调用作用域中设置特定的变量，提供者命令通常应当
实现为宏而非函数。这确保它不会引入新的变量作用域。

CMake 传递给依赖提供者的参数取决于请求的类型。第一个参数始终是
方法，而且它只会是设置提供者时所指定的 ``<methods>`` 之一。

``FIND_PACKAGE``
  ``<method-specific-args>`` 将是传给请求该依赖项的 :command:`find_package`
  调用的全部内容。因此，这些 ``<method-specific-args>`` 中的第一个将始终是依赖项的名称。
  对该方法而言，依赖项名称区分大小写，因为 :command:`find_package` 对它们也是区分大小写的。

  如果提供者命令满足了请求，它必须设置 :command:`find_package` 期望被设置的同一个变量。
  对于名为 ``depName`` 的依赖项，如果提供者满足了请求，就必须把 ``depName_FOUND`` 设置为
  true。如果提供者返回时没有设置该变量，CMake 将认为请求未被满足，并回退到内置实现。

  如果提供者需要在其处理过程中调用内置的 :command:`find_package`
  实现，可以在参数中加入 ``BYPASS_PROVIDER`` 关键字来做到这一点。

``FETCHCONTENT_MAKEAVAILABLE_SERIAL``
  ``<method-specific-args>`` 将是传给与所请求依赖项对应的
  :command:`FetchContent_Declare` 调用的全部内容，但有以下例外：

  * 如果 ``SOURCE_DIR`` 或 ``BINARY_DIR`` 不在最初声明的参数中，
    它们将以默认值补充加入。
  * 如果 :variable:`FETCHCONTENT_TRY_FIND_PACKAGE_MODE` 被设置为
    ``NEVER``，任何 ``FIND_PACKAGE_ARGS`` 都将被省略。
  * ``OVERRIDE_FIND_PACKAGE`` 关键字始终被省略。

  这些 ``<method-specific-args>`` 中的第一个将始终是依赖项的名称。对该方法而言，
  依赖项名称不区分大小写，因为 :module:`FetchContent` 对它们也是不区分大小写的。

  如果提供者满足了请求，它应当调用 :command:`FetchContent_SetPopulated`，并把依赖项的
  名称作为第一个参数传入。只有当提供者以与内置 :command:`FetchContent_MakeAvailable`
  命令完全相同的方式提供该依赖项的源目录和构建目录时，才应当给出传给该命令的 ``SOURCE_DIR``
  和 ``BINARY_DIR`` 参数。

  如果提供者返回时没有为指定的依赖项调用 :command:`FetchContent_SetPopulated`，CMake
  将认为请求未被满足，并回退到内置实现。

  注意，对该方法而言，空参数可能是有意义的（例如 ``GIT_SUBMODULES`` 关键字后面的空字符串）。
  因此，如果把这些参数转发给另一个命令，必须格外小心，避免这类参数被悄悄丢弃。

  如果设置了 ``FETCHCONTENT_SOURCE_DIR_<uppercaseDepName>``，那么对于该方法，
  依赖提供者将永远不会看到对 ``<depName>`` 依赖项的请求。用户设置这样的变量，就是在显式
  覆盖该依赖项的获取来源，同时也在承担责任：他们所用的覆盖版本必须满足该依赖项的任何要求，
  并与项目中使用它的其他部分兼容。根据 :variable:`FETCHCONTENT_TRY_FIND_PACKAGE_MODE`
  的值以及是否向 :command:`FetchContent_Declare` 给出了 ``OVERRIDE_FIND_PACKAGE``
  选项，设置了 ``FETCHCONTENT_SOURCE_DIR_<uppercaseDepName>`` 也可能使依赖提供者无法看到对
  ``find_package(depName)`` 调用的请求。

提供者示例
"""""""""""""""""

第一个示例只拦截 :command:`find_package` 调用。提供者命令运行一个外部工具，如果该工具
认识这个依赖项，就把相关构件复制到一个提供者专属的目录中，然后依靠内置实现去找到这些构件。
:command:`FetchContent_MakeAvailable` 调用不会经过该提供者。

.. code-block:: cmake
  :caption: mycomp_provider.cmake

  # 始终确保我们拥有此提供者所期望的策略设置
  cmake_minimum_required(VERSION 3.24)

  set(MYCOMP_PROVIDER_INSTALL_DIR ${CMAKE_BINARY_DIR}/mycomp_packages
    CACHE PATH "The directory this provider installs packages to"
  )
  # 告诉内置实现优先在我们的区域中查找，
  # 除非 find_package() 调用使用了 NO_..._PATH 选项将其排除
  list(APPEND CMAKE_MODULE_PATH ${MYCOMP_PROVIDER_INSTALL_DIR}/cmake)
  list(APPEND CMAKE_PREFIX_PATH ${MYCOMP_PROVIDER_INSTALL_DIR})

  macro(mycomp_provide_dependency method package_name)
    execute_process(
      COMMAND some_tool ${package_name} --installdir ${MYCOMP_PROVIDER_INSTALL_DIR}
      COMMAND_ERROR_IS_FATAL ANY
    )
  endmacro()

  cmake_language(
    SET_DEPENDENCY_PROVIDER mycomp_provide_dependency
    SUPPORTED_METHODS FIND_PACKAGE
  )

用户随后通常会像这样使用上面的文件： ::

  cmake -DCMAKE_PROJECT_TOP_LEVEL_INCLUDES=/path/to/mycomp_provider.cmake ...

下一个示例演示了一个接受两种方法、但只处理一个特定依赖项的提供者。它强制使用
:module:`FetchContent` 来提供 Google Test，而把所有其他依赖项留给 CMake 的内置实现去满足。
它接受几个不同的名称，这演示了绕开那些以不寻常或不可取的方式硬编码添加该特定依赖项的项目的一种
方法。该示例还演示了如何使用 :command:`list` 命令来保存可能被
:command:`FetchContent_MakeAvailable` 调用覆盖的变量。

.. code-block:: cmake
  :caption: mycomp_provider.cmake

  cmake_minimum_required(VERSION 3.24)

  # 因为我们很早就做了此声明，它会优先于项目稍后
  # 针对同一内容可能声明的任何细节
  include(FetchContent)
  FetchContent_Declare(
    googletest
    GIT_REPOSITORY https://github.com/google/googletest.git
    GIT_TAG        e2239ee6043f73722e7aa812a459f54a28552929 # release-1.11.0
  )

  # FIND_PACKAGE 和 FETCHCONTENT_MAKEAVAILABLE_SERIAL 两种方法
  # 都把包名或依赖项名称作为第一个随方法而定的参数。
  macro(mycomp_provide_dependency method dep_name)
    if("${dep_name}" MATCHES "^(gtest|googletest)$")
      # 保存当前的命令参数，以防我们被递归调用
      list(APPEND mycomp_provider_args ${method} ${dep_name})

      # 这会转发给内置的 FetchContent 实现；后者会检测对同一内容的
      # 递归调用，并在 dep_name 与当前调用相同时不再调用提供者。
      FetchContent_MakeAvailable(googletest)

      # 恢复我们的命令参数
      list(POP_BACK mycomp_provider_args dep_name method)

      # 告诉调用者我们已满足请求
      if("${method}" STREQUAL "FIND_PACKAGE")
        # 如果我们是从 find_package() 调用到达这里的，就需要设置它，
        # 因为我们用了另一种方法来满足请求。
        # 本示例假定项目只使用 gtest 目标，
        # 而不使用 FindGTest 模块可能定义的任何变量。
        set(${dep_name}_FOUND TRUE)
      elseif(NOT "${dep_name}" STREQUAL "googletest")
        # 我们使用了相同的方法，但得到的名称与实际填充所用的名称不同。
        # 把调用者所用的名称告知它。
        FetchContent_SetPopulated(${dep_name}
          SOURCE_DIR "${googletest_SOURCE_DIR}"
          BINARY_DIR "${googletest_BINARY_DIR}"
        )
      endif()
    endif()
  endmacro()

  cmake_language(
    SET_DEPENDENCY_PROVIDER mycomp_provide_dependency
    SUPPORTED_METHODS
      FIND_PACKAGE
      FETCHCONTENT_MAKEAVAILABLE_SERIAL
  )

最后一个示例演示了如何修改传给 :command:`find_package` 调用的参数。
它强制所有此类调用都带上 ``QUIET`` 关键字。它使用 ``BYPASS_PROVIDER``
关键字来防止针对同一依赖项递归调用提供者命令。

.. code-block:: cmake
  :caption: mycomp_provider.cmake

  cmake_minimum_required(VERSION 3.24)

  macro(mycomp_provide_dependency method)
    find_package(${ARGN} BYPASS_PROVIDER QUIET)
  endmacro()

  cmake_language(
    SET_DEPENDENCY_PROVIDER mycomp_provide_dependency
    SUPPORTED_METHODS FIND_PACKAGE
  )

获取当前消息日志级别
^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^

.. versionadded:: 3.25

.. signature::
  cmake_language(GET_MESSAGE_LOG_LEVEL <output_variable>)

  将当前 :command:`message` 日志级别写入给定的 ``<output_variable>``。

  可能的日志级别参见 :command:`message`。

  当前消息日志级别既可以通过 :manual:`cmake(1)` 程序的 :cmake-option:`--log-level`
  命令行选项设置，也可以通过 :variable:`CMAKE_MESSAGE_LOG_LEVEL` 变量设置。

  如果命令行选项和变量都设置了，命令行选项优先。如果二者都未设置，则返回默认日志级别。

终止脚本
^^^^^^^^^^^^^^^^^^^

.. versionadded:: 3.29

.. signature::
  cmake_language(EXIT <exit-code>)

  终止当前的 :option:`cmake -P` 脚本，并以 ``<exit-code>`` 退出。

  此命令仅在 :ref:`脚本模式 <Script Processing Mode>` 中有效。
  在该上下文之外使用将导致致命错误。

  ``<exit-code>`` 应当为非负值。如果 ``<exit-code>`` 为负，则行为
  未指明（例如，在 Windows 上错误码 -1 会变成 ``0xffffffff``，而在
  Linux 上会变成 255）。大于 255 的退出码可能不受底层 shell 或平台
  支持，且某些 shell 会对大于 125 的值做特殊解释。因此，建议只指定
  0 到 125 范围内的 ``<exit-code>``。

追踪控制
^^^^^^^^^^^^^

.. versionadded:: 4.2

.. signature::
  cmake_language(TRACE ON [EXPAND])
  cmake_language(TRACE OFF)
  :target:
    TRACE
    TRACE-OFF

  TRACE 子命令控制对当前进程内执行的 CMake 命令和宏的运行时追踪。启用后，追踪输出的格式与以
  :option:`cmake --trace` 或 :option:`cmake --trace-expand` 命令行选项启动 CMake 时相同。

  追踪作用域可以嵌套。多个 ``TRACE ON`` 调用可以同时处于活动状态，
  而每个 ``TRACE OFF`` 会停用一层嵌套。

  如果 CMake 是以 :option:`cmake --trace` 或 :option:`cmake --trace-expand` 运行的，
  这些选项会覆盖并全局强制 启用追踪，无论是否有 ``cmake_language(TRACE OFF)`` 调用。在这种
  情况下，该命令仍可被调用，但对追踪状态没有影响。

打印目标
^^^^^^^^^^^^^^^^

.. versionadded:: 4.5

.. signature::
  cmake_language(PRINT_TARGETS <filter>...)

  打印当前存在的所有目标的名称，每行一个，并附注其类型（例如 ``EXECUTABLE``、
  ``STATIC_LIBRARY``、 ``INTERFACE_LIBRARY``、 ``UTILITY``）。导入目标还会额外附注
  ``IMPORTED``。:ref:`别名目标 <Alias Targets>` 不会被列出；列出的是它们所别名的目标。

  输出按目标名称排序，并作为单条状态消息打印。每个 ``<filter>`` 可以是以下之一：

  ``REGEX <regex>``
    只列出名称匹配给定 :ref:`正则表达式 <CMake Language Regex Specification>`
    的目标。如果没有目标匹配，则会发出警告。

  ``IGNORE_CASE``
    对 ``REGEX`` 进行不区分大小写的匹配。仅在配合 ``REGEX`` 使用时有效。

  ``IMPORTED_ONLY``
    只列出 :ref:`导入目标 <Imported Targets>`。

  ``NO_IMPORTED``
    排除导入目标；只列出由本项目构建的目标。

  ``IMPORTED_ONLY`` 与 ``NO_IMPORTED`` 互斥。当二者都未给出时，导入目标和非导入目标都会被列出。

打印目标示例
"""""""""""""""""""""""""

.. code-block:: cmake

  add_executable(app main.c)
  add_library(util STATIC util.c)
  find_package(Threads REQUIRED)  # 提供导入目标 Threads::Threads

  cmake_language(PRINT_TARGETS REGEX "^(app|util)$" NO_IMPORTED)

输出如下： ::

  -- Printing targets...
   Non-imported targets matching REGEX '^(app|util)$' (case sensitive):
     app (EXECUTABLE)
     util (STATIC_LIBRARY)

Printing Variables
^^^^^^^^^^^^^^^^^^

.. versionadded:: 4.5

.. signature::
  cmake_language(PRINT_VARIABLES
    [{ ALL [<filter>...] | NAMED <vars>... }])

  Prints the values of variables in the current scope.  The set of
  variables to print may be specified by one of:

  ``ALL [<filter>...]`` (default)
    Enumerates every regular variable in the current scope and every
    cache entry, printing one entry per line.  Cache entries are annotated
    as ``CACHE{<name>}:<TYPE>`` (e.g.
    ``CACHE{CMAKE_INSTALL_PREFIX}:PATH = "/usr/local"``).  If a name
    corresponds to both a cache entry and a regular variable, both are printed.

    Each ``<filter>`` may be one of:

    ``NAME_REGEX <name-regex>``
      Print only variables whose name matches the given
      :ref:`regular expression <CMake Language Regex Specification>`.
    ``VALUE_REGEX <value-regex>``
      Print only variables whose value matches the given
      :ref:`regular expression <CMake Language Regex Specification>`.
    ``IGNORE_CASE``
      Lower-case both the pattern and the candidate string before matching,
      so ``NAME_REGEX`` and ``VALUE_REGEX`` match case-insensitively.

    When both regex filters are given, only variables matching both are
    printed.  Each filter may be given at most once; if one is repeated, only
    its last occurrence takes effect.

  ``NAMED <vars>...``
    Prints one ``<var> = "<value>"`` entry per line, in the order given.  Note
    that a regular variable shadows a cache entry of the same name.  A
    ``<var>`` that is not defined prints as ``<var> = <NOTFOUND>``; a variable
    set to the empty string is *defined* and prints as ``<var> = ""``.

Printing Variables Examples
"""""""""""""""""""""""""""

Printing a few specific variables:

.. code-block:: cmake

  cmake_language(
    PRINT_VARIABLES NAMED CMAKE_C_COMPILER CMAKE_MAJOR_VERSION NOT_SET
  )

Gives::

  -- Printing variables...
   Named variables:
     CMAKE_C_COMPILER = "/usr/bin/cc"
     CMAKE_MAJOR_VERSION = "4"
     NOT_SET = <NOTFOUND>

Enumerating user variables and cache entries:

.. code-block:: cmake

  set(MY_FLAG "on")
  set(MY_PATH "/some/path" CACHE FILEPATH "")
  cmake_language(PRINT_VARIABLES ALL NAME_REGEX "^MY_")

Gives::

  -- Printing variables...
   Variables in scope at '/path/to/CMakeLists.txt' matching name '^MY_' (case sensitive):
     MY_FLAG = "on"
     CACHE{MY_PATH}:FILEPATH = "/some/path"

Printing Properties
^^^^^^^^^^^^^^^^^^^

.. versionadded:: 4.5

.. signature::
  cmake_language(PRINT_PROPERTIES
    TARGETS <targets>... <options>...
   [{ ALL [<filter>...] | NAMED <properties>... }])
  :target: PRINT_PROPERTIES-TARGETS

  Prints the values of properties for the specified targets.
  The set of properties to print may be specified by one of:

  ``ALL [<filter>...]`` (default)
    Enumerates every property set on each named target, printing one entry
    per property.

    Each optional ``<filter>`` may be one of:

    ``PROPERTY_NAME_REGEX <name-regex>``
      Print properties whose name matches the given regular expression.
    ``PROPERTY_VALUE_REGEX <value-regex>``
      Print properties whose value matches the given regular expression.

    When both filters are given, only properties matching both are printed.
    Each filter may be given at most once; if one is repeated, only its last
    occurrence takes effect.

    If no property survives the regex filters for a given target, a
    ``CMake Warning`` is emitted in place of that target's block.

  ``NAMED <properties>...``
    Prints exactly the named properties on each entity, in the order given.
    A property that is not set prints as ``<NOTFOUND>``.

  The ``<options>...`` are:

  ``DEFERRED``
    Defers the print to generation time rather than running during
    configure.  Useful when the properties of interest are populated by
    later configure-time commands.  On its own it does not change which
    targets are visited - only the named targets are printed.

  ``FOLLOW_DEPENDENCIES``
    Implies ``DEFERRED``.  When set, the walk visits every target reachable
    from each named target through any linkage - ``PUBLIC``, ``INTERFACE``,
    ``PRIVATE``, and :genex:`$<LINK_ONLY:...>` - and prints the requested
    properties for each.

    .. note::
       ``FOLLOW_DEPENDENCIES`` does not turn on generator-expression
       evaluation for the property *values* this command prints.
       The only place generator expression evaluation happens is internal:
       on each visited target's link list (the effective ``LINK_LIBRARIES`` /
       ``INTERFACE_LINK_LIBRARIES``), evaluated solely to identify which
       dependencies are reachable.  Every printed property value,
       including the link-list properties themselves, is emitted exactly
       as stored, with generator expressions intact and unsubstituted.
       This matches the behavior of :command:`get_target_property`.

.. signature::
  cmake_language(PRINT_PROPERTIES SOURCES <sources>... NAMED <properties>...)
  cmake_language(PRINT_PROPERTIES DIRECTORIES <dirs>... NAMED <properties>...)
  cmake_language(PRINT_PROPERTIES TESTS <tests>... NAMED <properties>...)
  cmake_language(PRINT_PROPERTIES CACHE_ENTRIES <entries>... NAMED <properties>...)
  :target:
    PRINT_PROPERTIES-SOURCES
    PRINT_PROPERTIES-DIRECTORIES
    PRINT_PROPERTIES-TESTS
    PRINT_PROPERTIES-CACHE_ENTRIES

  Prints the values of properties for the specified source files, directories,
  tests, or cache entries.  Exactly one scope keyword must be specified.
  The set of properties to print must be specified by:

  ``NAMED <properties>...``
    Prints exactly the named properties on each entity, in the order given.
    A property that is not set prints as ``<NOTFOUND>``.

Printing Properties Examples
""""""""""""""""""""""""""""

Printing the ``LOCATION`` and ``INTERFACE_INCLUDE_DIRECTORIES`` properties for
both targets ``foo`` and ``bar``:

.. code-block:: cmake

  cmake_language(
    PRINT_PROPERTIES
    TARGETS foo bar
    NAMED LOCATION INTERFACE_INCLUDE_DIRECTORIES
  )

Gives::

  -- Printing properties...
   Properties for TARGET foo:
     foo.LOCATION = "/usr/lib/libfoo.so"
     foo.INTERFACE_INCLUDE_DIRECTORIES = "/usr/include;/usr/include/foo"
   Properties for TARGET bar:
     bar.LOCATION = "/usr/lib/libbar.so"
     bar.INTERFACE_INCLUDE_DIRECTORIES = "/usr/include;/usr/include/bar"

Printing all properties on a target, filtered to a couple of names:

.. code-block:: cmake

  add_library(my_lib src.cpp)

  cmake_language(
    PRINT_PROPERTIES
    TARGETS my_lib
    ALL
    PROPERTY_NAME_REGEX "AUTOMOC"
    PROPERTY_VALUE_REGEX "(ON|OFF)"
  )

Gives::

  -- Printing properties...
   All properties for TARGET my_lib matching name 'AUTOMOC' and value '(ON|OFF)':
     my_lib.AUTOMOC_COMPILER_PREDEFINES = "ON"
     my_lib.AUTOMOC_PATH_PREFIX = "OFF"

Deferring the print of one target's properties to generation time, without
visiting any dependencies:

.. code-block:: cmake

  add_executable(myexe main.c)

  cmake_language(
    PRINT_PROPERTIES
    TARGETS myexe
    DEFERRED
    NAMED SOURCES
  )

Gives::

  -- Printing properties...
   Properties for TARGET myexe:
     myexe.SOURCES = "main.c"

Printing a property on a target and every reachable dependency:

.. code-block:: cmake

  add_library(leaflib STATIC src.c)
  set_target_properties(leaflib PROPERTIES MY_PROP "leaf")

  add_library(mylib STATIC src.c)
  target_link_libraries(mylib PRIVATE leaflib)
  set_target_properties(mylib PROPERTIES MY_PROP "mylib")

  cmake_language(
    PRINT_PROPERTIES
    TARGETS mylib
    FOLLOW_DEPENDENCIES
    NAMED MY_PROP
  )

Gives::

  -- Printing properties...
   Properties for TARGET mylib (and all reachable):
     mylib.MY_PROP = "mylib"
     leaflib.MY_PROP = "leaf"
