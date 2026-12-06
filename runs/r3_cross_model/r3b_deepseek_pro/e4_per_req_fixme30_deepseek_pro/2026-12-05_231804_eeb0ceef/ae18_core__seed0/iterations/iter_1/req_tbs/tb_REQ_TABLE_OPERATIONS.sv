// Testbench for REQ_TABLE_OPERATIONS
// Verifies table read/write operations on ae18_core
module tb_REQ_TABLE_OPERATIONS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    wire wb_clk_o;
    wire wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0] iwb_dat_o;
    wire iwb_stb_o;
    wire iwb_we_o;
    wire [1:0] iwb_sel_o;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0] dwb_dat_o;
    wire dwb_stb_o;
    wire dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o)
    );

    // Memory models
    logic [15:0] i_mem [0:(1<<ISIZ)-1];
    logic [7:0]  d_mem [0:(1<<DSIZ)-1];

    // Expected state tracking
    logic [20:0] exp_tblptr;
    logic [7:0]  exp_tablat;
    logic [7:0]  exp_wreg;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response generation - instruction memory
    always_ff @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_ack_i) begin
            iwb_ack_i <= 1'b1;
            iwb_dat_i <= i_mem[iwb_adr_o[ISIZ-1:1]];
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Wishbone response generation - data memory
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_ack_i) begin
            dwb_ack_i <= 1'b1;
            if (dwb_we_o) begin
                d_mem[dwb_adr_o] <= dwb_dat_o;
            end
            dwb_dat_i <= d_mem[dwb_adr_o];
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Helper: reset DUT
    task automatic reset_dut;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Helper: wait cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Helper: load instruction word into program memory
    task automatic load_instr(input [ISIZ-1:0] addr, input [15:0] instr);
        i_mem[addr[ISIZ-1:1]] = instr;
    endtask

    // Helper: read SFR from data memory model
    function automatic [7:0] read_sfr(input [11:0] addr);
        return d_mem[addr];
    endfunction

    // Helper: write SFR to data memory model
    task automatic write_sfr(input [11:0] addr, input [7:0] val);
        d_mem[addr] = val;
    endtask

    // Helper: read byte from program memory (byte address)
    function automatic [7:0] read_imem_byte(input [ISIZ-1:0] byte_addr);
        logic [15:0] word;
        logic [7:0] result;
        word = i_mem[byte_addr[ISIZ-1:1]];
        if (byte_addr[0] == 1'b0)
            result = word[7:0];
        else
            result = word[15:8];
        return result;
    endfunction

    // Helper: write byte to program memory (byte address)
    task automatic write_imem_byte(input [ISIZ-1:0] byte_addr, input [7:0] data);
        logic [15:0] word;
        word = i_mem[byte_addr[ISIZ-1:1]];
        if (byte_addr[0] == 1'b0)
            word[7:0] = data;
        else
            word[15:8] = data;
        i_mem[byte_addr[ISIZ-1:1]] = word;
    endtask

    // Helper: set table pointer via SFR writes to data memory
    task automatic set_tblptr(input [20:0] ptr);
        write_sfr(12'hFF6, ptr[7:0]);       // TBLPTRL
        write_sfr(12'hFF7, ptr[15:8]);      // TBLPTRH
        write_sfr(12'hFF8, {5'b0, ptr[20:16]}); // TBLPTRU
        exp_tblptr = ptr;
    endtask

    // Helper: set TABLAT via SFR write
    task automatic set_tablat(input [7:0] val);
        write_sfr(12'hFF5, val);
        exp_tablat = val;
    endtask

    // Helper: set WREG via SFR write
    task automatic set_wreg(input [7:0] val);
        write_sfr(12'hFE8, val);
        exp_wreg = val;
    endtask

    // Helper: get current TBLPTR from SFRs
    function automatic [20:0] get_tblptr;
        logic [20:0] result;
        result = {read_sfr(12'hFF8)[2:0], read_sfr(12'hFF7), read_sfr(12'hFF6)};
        return result;
    endfunction

    // Helper: get current TABLAT from SFR
    function automatic [7:0] get_tablat;
        return read_sfr(12'hFF5);
    endfunction

    // Helper: get current WREG from SFR
    function automatic [7:0] get_wreg;
        return read_sfr(12'hFE8);
    endfunction

    // Check TBLPTR value
    task automatic check_tblptr(input [20:0] expected, input string msg);
        logic [20:0] actual;
        actual = get_tblptr();
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TBLPTR mismatch. Expected 0x%0h, got 0x%0h",
                   msg, expected, actual);
        end
    endtask

    // Check TABLAT value
    task automatic check_tablat(input [7:0] expected, input string msg);
        logic [7:0] actual;
        actual = get_tablat();
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TABLAT mismatch. Expected 0x%0h, got 0x%0h",
                   msg, expected, actual);
        end
    endtask

    // Check WREG value
    task automatic check_wreg(input [7:0] expected, input string msg);
        logic [7:0] actual;
        actual = get_wreg();
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - WREG mismatch. Expected 0x%0h, got 0x%0h",
                   msg, expected, actual);
        end
    endtask

    // Check program memory byte
    task automatic check_imem_byte(input [ISIZ-1:0] addr, input [7:0] expected, input string msg);
        logic [7:0] actual;
        actual = read_imem_byte(addr);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - IMEM[0x%0h] mismatch. Expected 0x%0h, got 0x%0h",
                   msg, addr, expected, actual);
        end
    endtask

    // Check data memory value
    task automatic check_dmem(input [11:0] addr, input [7:0] expected, input string msg);
        if (d_mem[addr] !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - DMEM[0x%0h] mismatch. Expected 0x%0h, got 0x%0h",
                   msg, addr, expected, d_mem[addr]);
        end
    endtask

    // Execute a single table instruction by loading it and running the core
    // The core fetches from PC after reset; we load instruction at address 0
    // and let the core execute it. We need enough cycles for fetch+execute.
    task automatic execute_table_instr(input [15:0] instr);
        // Load instruction at PC=0 (reset vector)
        load_instr(20'h00000, instr);
        // Wait for fetch, decode, execute, and writeback
        // Table operations may take multiple cycles due to memory access
        wait_cycles(8);
    endtask

    // ====================================================================
    // Test: table_read
    // TBLRD (no pointer change) - reads byte from program memory into TABLAT
    // ====================================================================
    task automatic test_table_read;
        logic [20:0] ptr;
        logic [7:0] expected_data;
        begin
            $display("Running test_table_read...");
            reset_dut();

            ptr = 21'h000100;
            set_tblptr(ptr);

            // Put known data in program memory at byte address 0x00100
            // Word address = 0x00080, low byte
            write_imem_byte(20'h00100, 8'hF0);
            expected_data = 8'hF0;

            // Execute TBLRD (opcode 0x0008)
            execute_table_instr(16'h0008);

            // Check TABLAT has the data
            check_tablat(expected_data, "table_read: TABLAT after TBLRD");

            // Check pointer unchanged
            check_tblptr(ptr, "table_read: TBLPTR unchanged");

            $display("PASS: table_read");
        end
    endtask

    // ====================================================================
    // Test: table_read_inc (post-increment)
    // TBLRD*+ reads byte, then increments pointer
    // ====================================================================
    task automatic test_table_read_inc;
        logic [20:0] ptr;
        logic [7:0] expected_data;
        begin
            $display("Running test_table_read_inc...");
            reset_dut();

            ptr = 21'h000200;
            set_tblptr(ptr);

            // Put data at byte address 0x00200
            write_imem_byte(20'h00200, 8'h3C);
            expected_data = 8'h3C;

            // Execute TBLRD*+ (opcode 0x0009)
            execute_table_instr(16'h0009);

            // Check TABLAT
            check_tablat(expected_data, "table_read_inc: TABLAT after TBLRD*+");

            // Check pointer incremented
            check_tblptr(ptr + 21'h1, "table_read_inc: TBLPTR incremented");

            $display("PASS: table_read_inc");
        end
    endtask

    // ====================================================================
    // Test: table_read_dec (post-decrement)
    // TBLRD*- reads byte, then decrements pointer
    // ====================================================================
    task automatic test_table_read_dec;
        logic [20:0] ptr;
        logic [7:0] expected_data;
        begin
            $display("Running test_table_read_dec...");
            reset_dut();

            ptr = 21'h000300;
            set_tblptr(ptr);

            // Put data at byte address 0x00300
            write_imem_byte(20'h00300, 8'h2D);
            expected_data = 8'h2D;

            // Execute TBLRD*- (opcode 0x000A)
            execute_table_instr(16'h000A);

            // Check TABLAT
            check_tablat(expected_data, "table_read_dec: TABLAT after TBLRD*-");

            // Check pointer decremented
            check_tblptr(ptr - 21'h1, "table_read_dec: TBLPTR decremented");

            $display("PASS: table_read_dec");
        end
    endtask

    // ====================================================================
    // Test: table_read_pre (pre-increment)
    // TBLRD+* increments pointer, then reads byte
    // ====================================================================
    task automatic test_table_read_pre;
        logic [20:0] ptr;
        logic [7:0] expected_data;
        begin
            $display("Running test_table_read_pre...");
            reset_dut();

            ptr = 21'h000400;
            set_tblptr(ptr);

            // Put data at byte address 0x00401 (pre-incremented)
            write_imem_byte(20'h00401, 8'h8C);
            expected_data = 8'h8C;

            // Execute TBLRD+* (opcode 0x000B)
            execute_table_instr(16'h000B);

            // Check TABLAT
            check_tablat(expected_data, "table_read_pre: TABLAT after TBLRD+*");

            // Check pointer pre-incremented
            check_tblptr(ptr + 21'h1, "table_read_pre: TBLPTR pre-incremented");

            $display("PASS: table_read_pre");
        end
    endtask

    // ====================================================================
    // Test: table_write
    // TBLWT (no pointer change) - writes TABLAT to program memory
    // ====================================================================
    task automatic test_table_write;
        logic [20:0] ptr;
        logic [7:0] write_data;
        begin
            $display("Running test_table_write...");
            reset_dut();

            ptr = 21'h000500;
            set_tblptr(ptr);

            // Set TABLAT with data to write
            write_data = 8'hAB;
            set_tablat(write_data);

            // Initialize program memory with known value
            write_imem_byte(20'h00500, 8'hFF);

            // Execute TBLWT (opcode 0x000C)
            execute_table_instr(16'h000C);

            // Check program memory written
            check_imem_byte(20'h00500, write_data, "table_write: IMEM after TBLWT");

            // Check pointer unchanged
            check_tblptr(ptr, "table_write: TBLPTR unchanged");

            // Check TABLAT unchanged
            check_tablat(write_data, "table_write: TABLAT unchanged");

            $display("PASS: table_write");
        end
    endtask

    // ====================================================================
    // Test: table_write_inc (post-increment)
    // TBLWT*+ writes TABLAT, then increments pointer
    // ====================================================================
    task automatic test_table_write_inc;
        logic [20:0] ptr;
        logic [7:0] write_data;
        begin
            $display("Running test_table_write_inc...");
            reset_dut();

            ptr = 21'h000600;
            set_tblptr(ptr);

            write_data = 8'hCD;
            set_tablat(write_data);

            write_imem_byte(20'h00600, 8'hFF);

            // Execute TBLWT*+ (opcode 0x000D)
            execute_table_instr(16'h000D);

            // Check program memory written
            check_imem_byte(20'h00600, write_data, "table_write_inc: IMEM after TBLWT*+");

            // Check pointer incremented
            check_tblptr(ptr + 21'h1, "table_write_inc: TBLPTR incremented");

            $display("PASS: table_write_inc");
        end
    endtask

    // ====================================================================
    // Test: table_write_dec (post-decrement)
    // TBLWT*- writes TABLAT, then decrements pointer
    // ====================================================================
    task automatic test_table_write_dec;
        logic [20:0] ptr;
        logic [7:0] write_data;
        begin
            $display("Running test_table_write_dec...");
            reset_dut();

            ptr = 21'h000700;
            set_tblptr(ptr);

            write_data = 8'hEF;
            set_tablat(write_data);

            write_imem_byte(20'h00700, 8'hFF);

            // Execute TBLWT*- (opcode 0x000E)
            execute_table_instr(16'h000E);

            // Check program memory written
            check_imem_byte(20'h00700, write_data, "table_write_dec: IMEM after TBLWT*-");

            // Check pointer decremented
            check_tblptr(ptr - 21'h1, "table_write_dec: TBLPTR decremented");

            $display("PASS: table_write_dec");
        end
    endtask

    // ====================================================================
    // Test: table_write_pre (pre-increment)
    // TBLWT+* increments pointer, then writes TABLAT
    // ====================================================================
    task automatic test_table_write_pre;
        logic [20:0] ptr;
        logic [7:0] write_data;
        begin
            $display("Running test_table_write_pre...");
            reset_dut();

            ptr = 21'h000800;
            set_tblptr(ptr);

            write_data = 8'h12;
            set_tablat(write_data);

            // Data will be written to byte address 0x00801 (pre-incremented)
            write_imem_byte(20'h00801, 8'hFF);

            // Execute TBLWT+* (opcode 0x000F)
            execute_table_instr(16'h000F);

            // Check program memory written at pre-incremented address
            check_imem_byte(20'h00801, write_data, "table_write_pre: IMEM after TBLWT+*");

            // Check pointer pre-incremented
            check_tblptr(ptr + 21'h1, "table_write_pre: TBLPTR pre-incremented");

            $display("PASS: table_write_pre");
        end
    endtask

    // ====================================================================
    // Test: table_pointer_inc
    // Verify pointer increment works correctly across boundaries
    // ====================================================================
    task automatic test_table_pointer_inc;
        logic [20:0] ptr;
        begin
            $display("Running test_table_pointer_inc...");
            reset_dut();

            // Test normal increment
            ptr = 21'h000000;
            set_tblptr(ptr);
            set_tablat(8'h00);
            write_imem_byte(20'h00000, 8'h00);

            execute_table_instr(16'h0009);  // TBLRD*+
            check_tblptr(ptr + 21'h1, "table_pointer_inc: normal increment");

            // Test increment across byte boundary within word
            ptr = 21'h000001;
            set_tblptr(ptr);
            write_imem_byte(20'h00001, 8'h00);

            execute_table_instr(16'h0009);  // TBLRD*+
            check_tblptr(ptr + 21'h1, "table_pointer_inc: increment across word boundary");

            // Test increment at high address
            ptr = 21'h1FFFFE;
            set_tblptr(ptr);
            write_imem_byte(20'h1FFFE, 8'h00);

            execute_table_instr(16'h0009);  // TBLRD*+
            check_tblptr(ptr + 21'h1, "table_pointer_inc: increment near max");

            // Test wrap-around (21-bit counter wraps at 0x1FFFFF)
            ptr = 21'h1FFFFF;
            set_tblptr(ptr);
            write_imem_byte(20'h1FFFF, 8'h00);

            execute_table_instr(16'h0009);  // TBLRD*+
            check_tblptr(21'h000000, "table_pointer_inc: wrap-around to zero");

            $display("PASS: table_pointer_inc");
        end
    endtask

    // ====================================================================
    // Test: table_pointer_dec
    // Verify pointer decrement works correctly across boundaries
    // ====================================================================
    task automatic test_table_pointer_dec;
        logic [20:0] ptr;
        begin
            $display("Running test_table_pointer_dec...");
            reset_dut();

            // Test normal decrement
            ptr = 21'h000010;
            set_tblptr(ptr);
            set_tablat(8'h00);
            write_imem_byte(20'h00010, 8'h00);

            execute_table_instr(16'h000A);  // TBLRD*-
            check_tblptr(ptr - 21'h1, "table_pointer_dec: normal decrement");

            // Test decrement across word boundary
            ptr = 21'h000100;
            set_tblptr(ptr);
            write_imem_byte(20'h00100, 8'h00);

            execute_table_instr(16'h000A);  // TBLRD*-
            check_tblptr(ptr - 21'h1, "table_pointer_dec: decrement across word boundary");

            // Test decrement from zero (wrap to max)
            ptr = 21'h000000;
            set_tblptr(ptr);
            write_imem_byte(20'h00000, 8'h00);

            execute_table_instr(16'h000A);  // TBLRD*-
            check_tblptr(21'h1FFFFF, "table_pointer_dec: wrap-around to max");

            $display("PASS: table_pointer_dec");
        end
    endtask

    // ====================================================================
    // Test: table operations with odd/even address byte selection
    // ====================================================================
    task automatic test_table_byte_addressing;
        logic [20:0] ptr;
        begin
            $display("Running test_table_byte_addressing...");
            reset_dut();

            // Test read from even address (low byte)
            ptr = 21'h000900;
            set_tblptr(ptr);
            write_imem_byte(20'h00900, 8'h12);
            write_imem_byte(20'h00901, 8'h34);

            execute_table_instr(16'h0008);  // TBLRD
            check_tablat(8'h12, "byte_addressing: read low byte from even address");

            // Test read from odd address (high byte)
            ptr = 21'h000901;
            set_tblptr(ptr);

            execute_table_instr(16'h0008);  // TBLRD
            check_tablat(8'h34, "byte_addressing: read high byte from odd address");

            // Test write to even address (low byte)
            ptr = 21'h000A00;
            set_tblptr(ptr);
            set_tablat(8'h56);
            write_imem_byte(20'h00A00, 8'hFF);
            write_imem_byte(20'h00A01, 8'hFF);

            execute_table_instr(16'h000C);  // TBLWT
            check_imem_byte(20'h00A00, 8'h56, "byte_addressing: write low byte to even address");
            // High byte should remain 0xFF
            if (read_imem_byte(20'h00A01) !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] byte_addressing: high byte corrupted on even write");
            end

            // Test write to odd address (high byte)
            ptr = 21'h000A01;
            set_tblptr(ptr);
            set_tablat(8'h78);
            write_imem_byte(20'h00A00, 8'hFF);
            write_imem_byte(20'h00A01, 8'hFF);

            execute_table_instr(16'h000C);  // TBLWT
            check_imem_byte(20'h00A01, 8'h78, "byte_addressing: write high byte to odd address");
            // Low byte should remain 0xFF
            if (read_imem_byte(20'h00A00) !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] byte_addressing: low byte corrupted on odd write");
            end

            $display("PASS: table_byte_addressing");
        end
    endtask

    // ====================================================================
    // Test: table operations sequence (read then write)
    // ====================================================================
    task automatic test_table_read_write_sequence;
        logic [20:0] ptr;
        begin
            $display("Running test_table_read_write_sequence...");
            reset_dut();

            // Set up initial data in program memory
            ptr = 21'h000B00;
            set_tblptr(ptr);
            write_imem_byte(20'h00B00, 8'hEF);
            write_imem_byte(20'h00B01, 8'hBE);

            // Read low byte
            execute_table_instr(16'h0008);  // TBLRD
            check_tablat(8'hEF, "sequence: read low byte");

            // Modify TABLAT and write back
            set_tablat(8'hCD);

            execute_table_instr(16'h000C);  // TBLWT
            check_imem_byte(20'h00B00, 8'hCD, "sequence: write modified byte");

            // Verify high byte unchanged
            if (read_imem_byte(20'h00B01) !== 8'hBE) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] sequence: high byte changed unexpectedly");
            end

            // Now read high byte using pre-increment
            execute_table_instr(16'h000B);  // TBLRD+* (pre-increment, then read)
            check_tablat(8'hBE, "sequence: read high byte after pre-inc");
            check_tblptr(ptr + 21'h2, "sequence: pointer after pre-inc read");

            $display("PASS: table_read_write_sequence");
        end
    endtask

    // ====================================================================
    // Test: table operations with all pointer modification modes
    // ====================================================================
    task automatic test_all_pointer_modes;
        logic [20:0] base_ptr;
        begin
            $display("Running test_all_pointer_modes...");
            reset_dut();

            base_ptr = 21'h000C00;

            // Set up data in program memory
            write_imem_byte(base_ptr, 8'hBB);
            write_imem_byte(base_ptr + 21'h1, 8'hAA);

            // Test TBLRD (no pointer change)
            set_tblptr(base_ptr);
            execute_table_instr(16'h0008);
            check_tblptr(base_ptr, "all_modes: TBLRD no change");
            check_tablat(8'hBB, "all_modes: TBLRD data");

            // Test TBLRD*+ (post-increment)
            set_tblptr(base_ptr);
            execute_table_instr(16'h0009);
            check_tblptr(base_ptr + 21'h1, "all_modes: TBLRD*+ increment");
            check_tablat(8'hBB, "all_modes: TBLRD*+ data");

            // Test TBLRD*- (post-decrement)
            set_tblptr(base_ptr + 21'h1);
            execute_table_instr(16'h000A);
            check_tblptr(base_ptr, "all_modes: TBLRD*- decrement");
            check_tablat(8'hAA, "all_modes: TBLRD*- data (high byte)");

            // Test TBLRD+* (pre-increment)
            set_tblptr(base_ptr);
            execute_table_instr(16'h000B);
            check_tblptr(base_ptr + 21'h1, "all_modes: TBLRD+* pre-increment");
            check_tablat(8'hAA, "all_modes: TBLRD+* data (high byte)");

            // Test TBLWT (no pointer change)
            set_tblptr(base_ptr + 21'h2);
            set_tablat(8'h11);
            write_imem_byte(base_ptr + 21'h2, 8'hFF);
            execute_table_instr(16'h000C);
            check_tblptr(base_ptr + 21'h2, "all_modes: TBLWT no change");
            check_imem_byte(base_ptr + 21'h2, 8'h11, "all_modes: TBLWT data");

            // Test TBLWT*+ (post-increment)
            set_tblptr(base_ptr + 21'h3);
            set_tablat(8'h22);
            write_imem_byte(base_ptr + 21'h3, 8'hFF);
            execute_table_instr(16'h000D);
            check_tblptr(base_ptr + 21'h4, "all_modes: TBLWT*+ increment");
            check_imem_byte(base_ptr + 21'h3, 8'h22, "all_modes: TBLWT*+ data");

            // Test TBLWT*- (post-decrement)
            set_tblptr(base_ptr + 21'h5);
            set_tablat(8'h33);
            write_imem_byte(base_ptr + 21'h5, 8'hFF);
            execute_table_instr(16'h000E);
            check_tblptr(base_ptr + 21'h4, "all_modes: TBLWT*- decrement");
            check_imem_byte(base_ptr + 21'h5, 8'h33, "all_modes: TBLWT*- data");

            // Test TBLWT+* (pre-increment)
            set_tblptr(base_ptr + 21'h6);
            set_tablat(8'h44);
            write_imem_byte(base_ptr + 21'h7, 8'hFF);
            execute_table_instr(16'h000F);
            check_tblptr(base_ptr + 21'h7, "all_modes: TBLWT+* pre-increment");
            check_imem_byte(base_ptr + 21'h7, 8'h44, "all_modes: TBLWT+* data");

            $display("PASS: all_pointer_modes");
        end
    endtask

    // ====================================================================
    // Test: table latch (TABLAT) holds data correctly
    // ====================================================================
    task automatic test_table_latch;
        logic [20:0] ptr;
        begin
            $display("Running test_table_latch...");
            reset_dut();

            // Write to TABLAT via SFR
            set_tablat(8'h5A);
            check_tablat(8'h5A, "latch: initial write");

            // Overwrite TABLAT
            set_tablat(8'hA5);
            check_tablat(8'hA5, "latch: overwrite");

            // Read from program memory should update TABLAT
            ptr = 21'h000D00;
            set_tblptr(ptr);
            write_imem_byte(20'h00D00, 8'h7E);

            execute_table_instr(16'h0008);  // TBLRD
            check_tablat(8'h7E, "latch: updated by TBLRD");

            // Write using TBLWT should not change TABLAT
            set_tablat(8'h99);
            write_imem_byte(20'h00D00, 8'hFF);
            execute_table_instr(16'h000C);  // TBLWT
            check_tablat(8'h99, "latch: unchanged after TBLWT");

            $display("PASS: table_latch");
        end
    endtask

    // ====================================================================
    // Test: table operations with maximum pointer values
    // ====================================================================
    task automatic test_table_boundary;
        logic [20:0] ptr;
        begin
            $display("Running test_table_boundary...");
            reset_dut();

            // Test at maximum program memory address
            ptr = 21'h1FFFFE;
            set_tblptr(ptr);
            set_tablat(8'hFF);
            write_imem_byte(20'h1FFFE, 8'h00);

            // TBLRD at max address
            execute_table_instr(16'h0008);
            check_tblptr(ptr, "boundary: TBLRD at max address");

            // TBLWT at max address
            execute_table_instr(16'h000C);
            check_imem_byte(ptr, 8'hFF, "boundary: TBLWT at max address");

            // TBLRD*+ at max address (should wrap)
            execute_table_instr(16'h0009);
            check_tblptr(ptr + 21'h1, "boundary: TBLRD*+ at max address");

            // Test at address 0
            ptr = 21'h000000;
            set_tblptr(ptr);
            set_tablat(8'h00);
            write_imem_byte(20'h00000, 8'hCD);
            write_imem_byte(20'h00001, 8'hAB);

            execute_table_instr(16'h0008);
            check_tablat(8'hCD, "boundary: TBLRD at address 0");

            // TBLRD*- at address 0 (should wrap to 0x1FFFFF)
            execute_table_instr(16'h000A);
            check_tblptr(21'h1FFFFF, "boundary: TBLRD*- wrap from 0");

            $display("PASS: table_boundary");
        end
    endtask

    // ====================================================================
    // Main test sequence
    // ====================================================================
    initial begin
        integer i;
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;

        // Initialize memory
        for (i = 0; i < (1<<ISIZ); i = i + 1) begin
            i_mem[i] = 16'h0000;
        end
        for (i = 0; i < (1<<DSIZ); i = i + 1) begin
            d_mem[i] = 8'h00;
        end

        // Initialize expected state
        exp_tblptr = 21'h000000;
        exp_tablat = 8'h00;
        exp_wreg = 8'h00;

        // Run all tests
        test_table_read();
        test_table_read_inc();
        test_table_read_dec();
        test_table_read_pre();
        test_table_write();
        test_table_write_inc();
        test_table_write_dec();
        test_table_write_pre();
        test_table_pointer_inc();
        test_table_pointer_dec();
        test_table_byte_addressing();
        test_table_read_write_sequence();
        test_all_pointer_modes();
        test_table_latch();
        test_table_boundary();

        $display("PASS: [REQ_TABLE_OPERATIONS]");
        $finish;
    end

endmodule
