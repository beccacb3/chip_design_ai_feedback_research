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
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o)
    );

    // Memory models
    logic [15:0] i_mem [0:(1<<ISIZ)-1];
    logic [7:0]  d_mem [0:(1<<DSIZ)-1];

    // Expected state tracking
    logic [20:0] exp_tblptr;   // 21-bit table pointer (TBLPTRU:TBLPTRH:TBLPTRL)
    logic [7:0]  exp_tablat;   // Table latch
    logic [7:0]  exp_wreg;     // Working register
    logic [7:0]  exp_status;   // STATUS register

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response generation
    // Instruction memory
    always_ff @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_ack_i) begin
            iwb_ack_i <= 1'b1;
            iwb_dat_i <= i_mem[iwb_adr_o[ISIZ-1:1]]; // word-aligned
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Data memory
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

    // Helper tasks
    task automatic reset_dut();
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

    // Load instruction into memory
    task automatic load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        i_mem[addr[ISIZ-1:1]] = instr;
    endtask

    // Load data into data memory
    task automatic load_data(input [DSIZ-1:0] addr, input [7:0] data);
        d_mem[addr] = data;
    endtask

    // Read data memory
    function automatic [7:0] read_data(input [DSIZ-1:0] addr);
        return d_mem[addr];
    endfunction

    // Wait for specific number of cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Set up table pointer via SFR writes
    task automatic set_tblptr(input [20:0] ptr);
        // Write TBLPTRL (0xFFF6)
        load_instruction(20'h00000, {8'h6E, ptr[7:0]});       // MOVWF TBLPTRL
        load_instruction(20'h00002, {8'h6E, ptr[15:8]});      // MOVWF TBLPTRH
        load_instruction(20'h00004, {8'h6E, ptr[20:16]});     // MOVWF TBLPTRU
        // We need to set WREG first, then move to SFR
        // Actually, we need proper instruction sequences
        // Let's use MOVLW + MOVWF
        // MOVLW k: 0000 1110 kkkk kkkk (0x0E kk)
        // MOVWF f: 0110 1110 ffff ffff (0x6E ff)
        // For TBLPTRL at 0xFFF6, MOVWF uses address 0xF6 in bank 15
        // But we need to handle banking. Let's use simpler approach:
        // We'll use the core's normal operation to set these up.
        // For now, we'll directly set the SFRs in data memory since
        // the core reads/writes them through the data bus.
        // TBLPTRL at 0xFFF6, TBLPTRH at 0xFFF7, TBLPTRU at 0xFFF8
        // TABLAT at 0xFFF5, WREG at 0xFFE8
        // These are in the data memory space (DSIZ=12, so 0x000 to 0xFFF)
        d_mem[12'hFF6] = ptr[7:0];
        d_mem[12'hFF7] = ptr[15:8];
        d_mem[12'hFF8] = {5'b0, ptr[20:16]};
        exp_tblptr = ptr;
    endtask

    // Set WREG directly
    task automatic set_wreg(input [7:0] val);
        d_mem[12'hFE8] = val;
        exp_wreg = val;
    endtask

    // Set TABLAT directly
    task automatic set_tablat(input [7:0] val);
        d_mem[12'hFF5] = val;
        exp_tablat = val;
    endtask

    // Set STATUS directly
    task automatic set_status(input [7:0] val);
        d_mem[12'hFD8] = val;
        exp_status = val;
    endtask

    // Read SFR from data memory
    function automatic [7:0] read_sfr(input [11:0] addr);
        return d_mem[addr];
    endfunction

    // Execute a single instruction and wait for completion
    task automatic execute_instruction(input [15:0] instr);
        // Load instruction at PC=0
        load_instruction(20'h00000, instr);
        // Wait for fetch and execute
        wait_cycles(4);
    endtask

    // Check table pointer value
    task automatic check_tblptr(input [20:0] expected, input string msg);
        logic [20:0] actual;
        actual = {read_sfr(12'hFF8)[2:0], read_sfr(12'hFF7), read_sfr(12'hFF6)};
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TBLPTR mismatch. Expected 0x%06x, got 0x%06x",
                   msg, expected, actual);
        end
    endtask

    // Check TABLAT value
    task automatic check_tablat(input [7:0] expected, input string msg);
        logic [7:0] actual;
        actual = read_sfr(12'hFF5);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TABLAT mismatch. Expected 0x%02x, got 0x%02x",
                   msg, expected, actual);
        end
    endtask

    // Check WREG value
    task automatic check_wreg(input [7:0] expected, input string msg);
        logic [7:0] actual;
        actual = read_sfr(12'hFE8);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - WREG mismatch. Expected 0x%02x, got 0x%02x",
                   msg, expected, actual);
        end
    endtask

    // Check data memory value
    task automatic check_dmem(input [11:0] addr, input [7:0] expected, input string msg);
        if (d_mem[addr] !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - DMEM[0x%03x] mismatch. Expected 0x%02x, got 0x%02x",
                   msg, addr, expected, d_mem[addr]);
        end
    endtask

    // Check instruction memory value
    task automatic check_imem(input [ISIZ-1:0] addr, input [7:0] expected, input string msg);
        logic [15:0] word;
        logic [7:0] actual;
        word = i_mem[addr[ISIZ-1:1]];
        if (addr[0] == 1'b0)
            actual = word[7:0];
        else
            actual = word[15:8];
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - IMEM[0x%05x] mismatch. Expected 0x%02x, got 0x%02x",
                   msg, addr, expected, actual);
        end
    endtask

    // ====================================================================
    // Test: table_read
    // TBLRD (no change to pointer) - reads byte from program memory into TABLAT
    // ====================================================================
    task automatic test_table_read();
        logic [20:0] ptr;
        logic [7:0] expected_data;
        begin
            $display("Running test_table_read...");
            reset_dut();

            // Set up table pointer
            ptr = 21'h000100;
            set_tblptr(ptr);

            // Put known data in program memory at that address
            // Program memory is word-addressable, 16-bit words
            // Byte address 0x00100 -> word address 0x00080, low byte
            i_mem[20'h00080] = 16'hA5F0;  // low byte = 0xF0, high byte = 0xA5
            expected_data = 8'hF0;  // low byte at even address

            // Execute TBLRD (opcode for TBLRD is 0x0008? Let's check typical PIC18 encoding)
            // TBLRD*: 0000 0000 0000 1000 = 0x0008
            // TBLRD*+: 0000 0000 0000 1001 = 0x0009
            // TBLRD*-: 0000 0000 0000 1010 = 0x000A
            // TBLRD+*: 0000 0000 0000 1011 = 0x000B
            execute_instruction(16'h0008);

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
    task automatic test_table_read_inc();
        logic [20:0] ptr;
        logic [7:0] expected_data;
        begin
            $display("Running test_table_read_inc...");
            reset_dut();

            ptr = 21'h000200;
            set_tblptr(ptr);

            // Put data at byte address 0x00200 (word 0x00100, low byte)
            i_mem[20'h00100] = 16'h5A3C;  // low byte = 0x3C
            expected_data = 8'h3C;

            // Execute TBLRD*+
            execute_instruction(16'h0009);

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
    task automatic test_table_read_dec();
        logic [20:0] ptr;
        logic [7:0] expected_data;
        begin
            $display("Running test_table_read_dec...");
            reset_dut();

            ptr = 21'h000300;
            set_tblptr(ptr);

            // Put data at byte address 0x00300 (word 0x00180, low byte)
            i_mem[20'h00180] = 16'h7B2D;  // low byte = 0x2D
            expected_data = 8'h2D;

            // Execute TBLRD*-
            execute_instruction(16'h000A);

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
    task automatic test_table_read_pre();
        logic [20:0] ptr;
        logic [7:0] expected_data;
        begin
            $display("Running test_table_read_pre...");
            reset_dut();

            ptr = 21'h000400;
            set_tblptr(ptr);

            // Put data at byte address 0x00401 (word 0x00200, high byte)
            i_mem[20'h00200] = 16'h8C4E;  // high byte = 0x8C
            expected_data = 8'h8C;

            // Execute TBLRD+*
            execute_instruction(16'h000B);

            // Check TABLAT
            check_tablat(expected_data, "table_read_pre: TABLAT after TBLRD+*");

            // Check pointer pre-incremented
            check_tblptr(ptr + 21'h1, "table_read_pre: TBLPTR pre-incremented");

            $display("PASS: table_read_pre");
        end
    endtask

    // ====================================================================
    // Test: table_write
    // TBLWT (no change to pointer) - writes TABLAT to program memory
    // ====================================================================
    task automatic test_table_write();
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
            i_mem[20'h00280] = 16'hFFFF;  // word at byte address 0x00500

            // Execute TBLWT (0x000C)
            execute_instruction(16'h000C);

            // Check program memory written (low byte at even address)
            check_imem(20'h00500, write_data, "table_write: IMEM after TBLWT");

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
    task automatic test_table_write_inc();
        logic [20:0] ptr;
        logic [7:0] write_data;
        begin
            $display("Running test_table_write_inc...");
            reset_dut();

            ptr = 21'h000600;
            set_tblptr(ptr);

            write_data = 8'hCD;
            set_tablat(write_data);

            i_mem[20'h00300] = 16'hFFFF;

            // Execute TBLWT*+ (0x000D)
            execute_instruction(16'h000D);

            // Check program memory written
            check_imem(20'h00600, write_data, "table_write_inc: IMEM after TBLWT*+");

            // Check pointer incremented
            check_tblptr(ptr + 21'h1, "table_write_inc: TBLPTR incremented");

            $display("PASS: table_write_inc");
        end
    endtask

    // ====================================================================
    // Test: table_write_dec (post-decrement)
    // TBLWT*- writes TABLAT, then decrements pointer
    // ====================================================================
    task automatic test_table_write_dec();
        logic [20:0] ptr;
        logic [7:0] write_data;
        begin
            $display("Running test_table_write_dec...");
            reset_dut();

            ptr = 21'h000700;
            set_tblptr(ptr);

            write_data = 8'hEF;
            set_tablat(write_data);

            i_mem[20'h00380] = 16'hFFFF;

            // Execute TBLWT*- (0x000E)
            execute_instruction(16'h000E);

            // Check program memory written
            check_imem(20'h00700, write_data, "table_write_dec: IMEM after TBLWT*-");

            // Check pointer decremented
            check_tblptr(ptr - 21'h1, "table_write_dec: TBLPTR decremented");

            $display("PASS: table_write_dec");
        end
    endtask

    // ====================================================================
    // Test: table_write_pre (pre-increment)
    // TBLWT+* increments pointer, then writes TABLAT
    // ====================================================================
    task automatic test_table_write_pre();
        logic [20:0] ptr;
        logic [7:0] write_data;
        begin
            $display("Running test_table_write_pre...");
            reset_dut();

            ptr = 21'h000800;
            set_tblptr(ptr);

            write_data = 8'h12;
            set_tablat(write_data);

            // Data will be written to byte address 0x00801 (word 0x00400, high byte)
            i_mem[20'h00400] = 16'hFFFF;

            // Execute TBLWT+* (0x000F)
            execute_instruction(16'h000F);

            // Check program memory written at pre-incremented address
            check_imem(20'h00801, write_data, "table_write_pre: IMEM after TBLWT+*");

            // Check pointer pre-incremented
            check_tblptr(ptr + 21'h1, "table_write_pre: TBLPTR pre-incremented");

            $display("PASS: table_write_pre");
        end
    endtask

    // ====================================================================
    // Test: table_pointer_inc
    // Verify pointer increment works correctly across boundaries
    // ====================================================================
    task automatic test_table_pointer_inc();
        logic [20:0] ptr;
        begin
            $display("Running test_table_pointer_inc...");
            reset_dut();

            // Test normal increment
            ptr = 21'h000000;
            set_tblptr(ptr);
            set_tablat(8'h00);
            i_mem[20'h00000] = 16'h0000;

            execute_instruction(16'h0009);  // TBLRD*+

            check_tblptr(ptr + 21'h1, "table_pointer_inc: normal increment");

            // Test increment across byte boundary within word
            ptr = 21'h000001;
            set_tblptr(ptr);
            i_mem[20'h00000] = 16'h0000;  // high byte at address 1

            execute_instruction(16'h0009);  // TBLRD*+

            check_tblptr(ptr + 21'h1, "table_pointer_inc: increment across word boundary");

            // Test increment at high address
            ptr = 21'h1FFFFE;
            set_tblptr(ptr);
            i_mem[20'h0FFFF] = 16'h0000;

            execute_instruction(16'h0009);  // TBLRD*+

            check_tblptr(ptr + 21'h1, "table_pointer_inc: increment near max");

            // Test wrap-around (if applicable - 21-bit counter wraps at 0x1FFFFF)
            ptr = 21'h1FFFFF;
            set_tblptr(ptr);
            i_mem[20'h0FFFF] = 16'h0000;  // high byte of last word

            execute_instruction(16'h0009);  // TBLRD*+

            // Should wrap to 0
            check_tblptr(21'h000000, "table_pointer_inc: wrap-around to zero");

            $display("PASS: table_pointer_inc");
        end
    endtask

    // ====================================================================
    // Test: table_pointer_dec
    // Verify pointer decrement works correctly across boundaries
    // ====================================================================
    task automatic test_table_pointer_dec();
        logic [20:0] ptr;
        begin
            $display("Running test_table_pointer_dec...");
            reset_dut();

            // Test normal decrement
            ptr = 21'h000010;
            set_tblptr(ptr);
            set_tablat(8'h00);
            i_mem[20'h00008] = 16'h0000;

            execute_instruction(16'h000A);  // TBLRD*-

            check_tblptr(ptr - 21'h1, "table_pointer_dec: normal decrement");

            // Test decrement across word boundary
            ptr = 21'h000100;
            set_tblptr(ptr);
            i_mem[20'h0007F] = 16'h0000;  // high byte of previous word

            execute_instruction(16'h000A);  // TBLRD*-

            check_tblptr(ptr - 21'h1, "table_pointer_dec: decrement across word boundary");

            // Test decrement from zero (wrap to max)
            ptr = 21'h000000;
            set_tblptr(ptr);
            i_mem[20'h0FFFF] = 16'h0000;  // high byte of last word

            execute_instruction(16'h000A);  // TBLRD*-

            check_tblptr(21'h1FFFFF, "table_pointer_dec: wrap-around to max");

            $display("PASS: table_pointer_dec");
        end
    endtask

    // ====================================================================
    // Test: table operations with odd/even address byte selection
    // ====================================================================
    task automatic test_table_byte_addressing();
        logic [20:0] ptr;
        begin
            $display("Running test_table_byte_addressing...");
            reset_dut();

            // Test read from even address (low byte)
            ptr = 21'h000900;
            set_tblptr(ptr);
            i_mem[20'h00480] = 16'h3412;  // low=0x12, high=0x34

            execute_instruction(16'h0008);  // TBLRD
            check_tablat(8'h12, "byte_addressing: read low byte from even address");

            // Test read from odd address (high byte)
            ptr = 21'h000901;
            set_tblptr(ptr);

            execute_instruction(16'h0008);  // TBLRD
            check_tablat(8'h34, "byte_addressing: read high byte from odd address");

            // Test write to even address (low byte)
            ptr = 21'h000A00;
            set_tblptr(ptr);
            set_tablat(8'h56);
            i_mem[20'h00500] = 16'hFFFF;

            execute_instruction(16'h000C);  // TBLWT
            check_imem(20'h00A00, 8'h56, "byte_addressing: write low byte to even address");
            // High byte should remain 0xFF
            if (i_mem[20'h00500][15:8] !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] byte_addressing: high byte corrupted on even write");
            end

            // Test write to odd address (high byte)
            ptr = 21'h000A01;
            set_tblptr(ptr);
            set_tablat(8'h78);
            i_mem[20'h00500] = 16'hFFFF;

            execute_instruction(16'h000C);  // TBLWT
            check_imem(20'h00A01, 8'h78, "byte_addressing: write high byte to odd address");
            // Low byte should remain 0xFF
            if (i_mem[20'h00500][7:0] !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] byte_addressing: low byte corrupted on odd write");
            end

            $display("PASS: table_byte_addressing");
        end
    endtask

    // ====================================================================
    // Test: table operations sequence (read then write)
    // ====================================================================
    task automatic test_table_read_write_sequence();
        logic [20:0] ptr;
        begin
            $display("Running test_table_read_write_sequence...");
            reset_dut();

            // Set up initial data in program memory
            ptr = 21'h000B00;
            set_tblptr(ptr);
            i_mem[20'h00580] = 16'hBEEF;  // low=0xEF, high=0xBE

            // Read low byte
            execute_instruction(16'h0008);  // TBLRD
            check_tablat(8'hEF, "sequence: read low byte");

            // Modify TABLAT and write back
            set_tablat(8'hCD);

            execute_instruction(16'h000C);  // TBLWT
            check_imem(20'h00B00, 8'hCD, "sequence: write modified byte");

            // Verify high byte unchanged
            if (i_mem[20'h00580][15:8] !== 8'hBE) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] sequence: high byte changed unexpectedly");
            end

            // Now read high byte using pre-increment
            execute_instruction(16'h000B);  // TBLRD+* (pre-increment, then read)
            check_tablat(8'hBE, "sequence: read high byte after pre-inc");
            check_tblptr(ptr + 21'h2, "sequence: pointer after pre-inc read");

            $display("PASS: table_read_write_sequence");
        end
    endtask

    // ====================================================================
    // Test: table operations with all pointer modification modes
    // ====================================================================
    task automatic test_all_pointer_modes();
        logic [20:0] base_ptr;
        begin
            $display("Running test_all_pointer_modes...");
            reset_dut();

            base_ptr = 21'h000C00;

            // Test TBLRD (no pointer change)
            set_tblptr(base_ptr);
            i_mem[20'h00600] = 16'hAABB;
            execute_instruction(16'h0008);
            check_tblptr(base_ptr, "all_modes: TBLRD no change");
            check_tablat(8'hBB, "all_modes: TBLRD data");

            // Test TBLRD*+ (post-increment)
            set_tblptr(base_ptr);
            execute_instruction(16'h0009);
            check_tblptr(base_ptr + 21'h1, "all_modes: TBLRD*+ increment");
            check_tablat(8'hBB, "all_modes: TBLRD*+ data");

            // Test TBLRD*- (post-decrement)
            set_tblptr(base_ptr + 21'h1);
            i_mem[20'h00600] = 16'hAABB;  // restore
            execute_instruction(16'h000A);
            check_tblptr(base_ptr, "all_modes: TBLRD*- decrement");
            check_tablat(8'hAA, "all_modes: TBLRD*- data (high byte)");

            // Test TBLRD+* (pre-increment)
            set_tblptr(base_ptr);
            execute_instruction(16'h000B);
            check_tblptr(base_ptr + 21'h1, "all_modes: TBLRD+* pre-increment");
            check_tablat(8'hAA, "all_modes: TBLRD+* data (high byte)");

            // Test TBLWT (no pointer change)
            set_tblptr(base_ptr + 21'h2);
            set_tablat(8'h11);
            i_mem[20'h00601] = 16'hFFFF;
            execute_instruction(16'h000C);
            check_tblptr(base_ptr + 21'h2, "all_modes: TBLWT no change");
            check_imem(base_ptr + 21'h2, 8'h11, "all_modes: TBLWT data");

            // Test TBLWT*+ (post-increment)
            set_tblptr(base_ptr + 21'h3);
            set_tablat(8'h22);
            i_mem[20'h00601] = 16'hFFFF;
            execute_instruction(16'h000D);
            check_tblptr(base_ptr + 21'h4, "all_modes: TBLWT*+ increment");
            check_imem(base_ptr + 21'h3, 8'h22, "all_modes: TBLWT*+ data");

            // Test TBLWT*- (post-decrement)
            set_tblptr(base_ptr + 21'h5);
            set_tablat(8'h33);
            i_mem[20'h00602] = 16'hFFFF;
            execute_instruction(16'h000E);
            check_tblptr(base_ptr + 21'h4, "all_modes: TBLWT*- decrement");
            check_imem(base_ptr + 21'h5, 8'h33, "all_modes: TBLWT*- data");

            // Test TBLWT+* (pre-increment)
            set_tblptr(base_ptr + 21'h6);
            set_tablat(8'h44);
            i_mem[20'h00603] = 16'hFFFF;
            execute_instruction(16'h000F);
            check_tblptr(base_ptr + 21'h7, "all_modes: TBLWT+* pre-increment");
            check_imem(base_ptr + 21'h7, 8'h44, "all_modes: TBLWT+* data");

            $display("PASS: all_pointer_modes");
        end
    endtask

    // ====================================================================
    // Test: table latch (TABLAT) holds data correctly
    // ====================================================================
    task automatic test_table_latch();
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
            i_mem[20'h00680] = 16'h3C7E;  // low=0x7E

            execute_instruction(16'h0008);  // TBLRD
            check_tablat(8'h7E, "latch: updated by TBLRD");

            // Write using TBLWT should not change TABLAT
            set_tablat(8'h99);
            i_mem[20'h00680] = 16'hFFFF;
            execute_instruction(16'h000C);  // TBLWT
            check_tablat(8'h99, "latch: unchanged after TBLWT");

            $display("PASS: table_latch");
        end
    endtask

    // ====================================================================
    // Test: table operations with maximum pointer values
    // ====================================================================
    task automatic test_table_boundary();
        logic [20:0] ptr;
        begin
            $display("Running test_table_boundary...");
            reset_dut();

            // Test at maximum program memory address
            ptr = 21'h1FFFFE;  // even address near max
            set_tblptr(ptr);
            set_tablat(8'hFF);
            i_mem[20'h0FFFF] = 16'h0000;

            // TBLRD at max address
            execute_instruction(16'h0008);
            check_tblptr(ptr, "boundary: TBLRD at max address");

            // TBLWT at max address
            execute_instruction(16'h000C);
            check_imem(ptr, 8'hFF, "boundary: TBLWT at max address");

            // TBLRD*+ at max address (should wrap)
            execute_instruction(16'h0009);
            check_tblptr(ptr + 21'h1, "boundary: TBLRD*+ at max address");

            // Test at address 0
            ptr = 21'h000000;
            set_tblptr(ptr);
            set_tablat(8'h00);
            i_mem[20'h00000] = 16'hABCD;

            execute_instruction(16'h0008);
            check_tablat(8'hCD, "boundary: TBLRD at address 0");

            // TBLRD*- at address 0 (should wrap to 0x1FFFFF)
            execute_instruction(16'h000A);
            check_tblptr(21'h1FFFFF, "boundary: TBLRD*- wrap from 0");

            $display("PASS: table_boundary");
        end
    endtask

    // ====================================================================
    // Main test sequence
    // ====================================================================
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;

        // Initialize memory
        foreach (i_mem[i]) i_mem[i] = 16'h0000;
        foreach (d_mem[i]) d_mem[i] = 8'h00;

        // Initialize expected state
        exp_tblptr = 21'h000000;
        exp_tablat = 8'h00;
        exp_wreg = 8'h00;
        exp_status = 8'h00;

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
