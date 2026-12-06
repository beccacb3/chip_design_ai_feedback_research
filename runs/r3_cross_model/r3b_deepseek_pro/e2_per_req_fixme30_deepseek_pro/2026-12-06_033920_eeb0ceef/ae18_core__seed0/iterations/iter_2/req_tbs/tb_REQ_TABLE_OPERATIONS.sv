// Testbench for REQ_TABLE_OPERATIONS
// Verifies table read/write operations on ae18_core by driving actual
// instructions through the DUT's instruction Wishbone bus and reading
// back results via the data Wishbone bus.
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

    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o;
    logic iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o;
    logic dwb_we_o;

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
    logic [15:0] instr_mem [0:((1<<ISIZ)-1)];
    logic [7:0]  data_mem  [0:((1<<DSIZ)-1)];

    // SFR addresses (from specification)
    localparam [15:0] aTABLAT   = 16'hFFF5;
    localparam [15:0] aTBLPTRL  = 16'hFFF6;
    localparam [15:0] aTBLPTRH  = 16'hFFF7;
    localparam [15:0] aTBLPTRU  = 16'hFFF8;
    localparam [15:0] aPCL      = 16'hFFF9;
    localparam [15:0] aPCLATH   = 16'hFFFA;
    localparam [15:0] aPCLATU   = 16'hFFFB;
    localparam [15:0] aSTKPTR   = 16'hFFFC;
    localparam [15:0] aTOSL     = 16'hFFFD;
    localparam [15:0] aTOSH     = 16'hFFFE;
    localparam [15:0] aTOSU     = 16'hFFFF;
    localparam [15:0] aWREG     = 16'hFFE8;
    localparam [15:0] aBSR      = 16'hFFE0;
    localparam [15:0] aSTATUS   = 16'hFFD8;
    localparam [15:0] aFSR0L    = 16'hFFE9;
    localparam [15:0] aFSR0H    = 16'hFFEA;
    localparam [15:0] aINDF0    = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0  = 16'hFFEC;

    // Table operation opcodes (from specification parameters)
    localparam [3:0] MXTBL_RD    = 4'h8;
    localparam [3:0] MXTBL_RDINC = 4'h9;
    localparam [3:0] MXTBL_RDDEC = 4'hA;
    localparam [3:0] MXTBL_RDPRE = 4'hB;
    localparam [3:0] MXTBL_WT    = 4'hC;
    localparam [3:0] MXTBL_WTINC = 4'hD;
    localparam [3:0] MXTBL_WTDEC = 4'hE;
    localparam [3:0] MXTBL_WTPRE = 4'hF;

    // Expected state tracking
    logic [7:0]  expected_tablat;
    logic [20:0] expected_tblptr;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response generation - instruction memory
    always_ff @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_ack_i) begin
            iwb_ack_i <= 1'b1;
            iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]];
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Wishbone response generation - data memory
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_ack_i) begin
            dwb_ack_i <= 1'b1;
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] <= dwb_dat_o;
            end else begin
                dwb_dat_i <= data_mem[dwb_adr_o];
            end
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Helper: get byte from instruction memory at byte address
    function automatic [7:0] get_instr_byte(input [20:0] byte_addr);
        logic [ISIZ-2:0] word_addr;
        logic [3:0] bit_sel;
        word_addr = byte_addr[20:1];
        bit_sel   = byte_addr[0] ? 4'd15 : 4'd8;
        get_instr_byte = instr_mem[word_addr][bit_sel -: 8];
    endfunction

    // Helper: set byte in instruction memory at byte address
    function automatic void set_instr_byte(input [20:0] byte_addr, input [7:0] value);
        logic [ISIZ-2:0] word_addr;
        logic [3:0] bit_sel;
        word_addr = byte_addr[20:1];
        bit_sel   = byte_addr[0] ? 4'd15 : 4'd8;
        instr_mem[word_addr][bit_sel -: 8] = value;
    endfunction

    // Helper: read a data memory SFR (returns value via data bus read)
    task automatic read_sfr(input [15:0] sfr_addr, output [7:0] value);
        // The DUT will read this SFR when executing a MOV instruction
        // that uses the SFR address as source. We just return the
        // current data_mem value.
        value = data_mem[sfr_addr[DSIZ-1:0]];
    endtask

    // Helper: write a data memory SFR
    task automatic write_sfr(input [15:0] sfr_addr, input [7:0] value);
        data_mem[sfr_addr[DSIZ-1:0]] = value;
    endtask

    // Build a table operation instruction
    // Table operations use a specific opcode format.
    // Based on the specification, table instructions are encoded as:
    //   1111 xxxx xxxx xxxx  where xxxx encodes the table operation type
    // We use the MXTBL_* parameter values in the lower nibble.
    function automatic [15:0] build_tbl_instr(input [3:0] tbl_op);
        build_tbl_instr = {4'hF, tbl_op, 8'h00};
    endfunction

    // Build a MOVLW instruction (move literal to WREG)
    // MOVLW: 0000 1110 kkkk kkkk
    function automatic [15:0] build_movlw(input [7:0] literal);
        build_movlw = {8'h0E, literal};
    endfunction

    // Build a MOVWF instruction (move WREG to file register)
    // MOVWF: 0000 0001 ffff ffff
    function automatic [15:0] build_movwf(input [7:0] file_addr);
        build_movwf = {8'h01, file_addr};
    endfunction

    // Build a MOVF instruction (move file register to WREG)
    // MOVF: 0001 0000 ffff ffff
    function automatic [15:0] build_movf(input [7:0] file_addr);
        build_movf = {8'h10, file_addr};
    endfunction

    // Build a GOTO instruction
    // GOTO: 1110 1111 kkkk kkkk kkkk kkkk (2 words)
    // For simplicity, we use relative branches or just place instructions
    // sequentially and let PC increment naturally.
    // We'll use NOP for padding: 0000 0000 0000 0000
    function automatic [15:0] build_nop();
        build_nop = 16'h0000;
    endfunction

    // Build a BSF instruction (bit set file register)
    // BSF: 1000 bbb ffff ffff
    function automatic [15:0] build_bsf(input [2:0] bit_num, input [7:0] file_addr);
        build_bsf = {5'h10, bit_num, file_addr};
    endfunction

    // Build a BCF instruction (bit clear file register)
    // BCF: 1001 bbb ffff ffff
    function automatic [15:0] build_bcf(input [2:0] bit_num, input [7:0] file_addr);
        build_bcf = {5'h12, bit_num, file_addr};
    endfunction

    // Build a MOVFF instruction (move file to file) - 2 words
    // MOVFF: 1100 ffff ffff ffff  1111 ffff ffff ffff
    function automatic [15:0] build_movff_src(input [11:0] src_addr);
        build_movff_src = {4'hC, src_addr};
    endfunction

    function automatic [15:0] build_movff_dst(input [11:0] dst_addr);
        build_movff_dst = {4'hF, dst_addr};
    endfunction

    // Program counter tracking
    logic [20:0] current_pc;

    // Load a program into instruction memory starting at a given word address
    task automatic load_program(input [ISIZ-2:0] start_addr, input [15:0] instrs [], input int count);
        for (int i = 0; i < count; i++) begin
            instr_mem[start_addr + i] = instrs[i];
        end
    endtask

    // Reset the DUT
    task automatic reset_dut();
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_dat_i <= 8'h00;
        // Clear memories
        for (int i = 0; i < (1<<ISIZ); i++) instr_mem[i] = 16'h0000;
        for (int i = 0; i < (1<<DSIZ); i++) data_mem[i] = 8'h00;
        expected_tablat = 8'h00;
        expected_tblptr = 21'h000000;
        current_pc = 21'h000000;
        repeat(10) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Wait for specific number of cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Wait until no bus activity
    task automatic wait_idle();
        int idle_count;
        idle_count = 0;
        while (idle_count < 20) begin
            @(posedge clk_i);
            if (!iwb_stb_o && !dwb_stb_o)
                idle_count++;
            else
                idle_count = 0;
        end
    endtask

    // Set up TBLPTR via SFR writes and track expected value
    task automatic set_tblptr(input [20:0] value);
        // Write TBLPTRL, TBLPTRH, TBLPTRU via data memory
        write_sfr(aTBLPTRL, value[7:0]);
        write_sfr(aTBLPTRH, value[15:8]);
        write_sfr(aTBLPTRU, {3'b000, value[20:16]});
        expected_tblptr = value;
    endtask

    // Set up TABLAT expected value
    task automatic set_tablat(input [7:0] value);
        write_sfr(aTABLAT, value);
        expected_tablat = value;
    endtask

    // Execute a sequence of instructions and wait for completion
    // The program is loaded at address 0, and we let the DUT run.
    task automatic run_program(input [15:0] instrs [], input int count);
        // Load program at address 0
        load_program(20'h00000, instrs, count);
        // Fill rest with NOPs
        for (int i = count; i < 16; i++) begin
            instr_mem[20'h00000 + i] = build_nop();
        end
        // Wait for DUT to execute
        wait_idle();
    endtask

    // Read TABLAT from DUT by executing a MOVF aTABLAT, W instruction
    // and then MOVWF to a known data memory location, then read that location.
    task automatic read_tablat_from_dut(output [7:0] value);
        logic [15:0] prog [];
        prog = new [4];
        // MOVF aTABLAT, W  -> WREG = TABLAT
        prog[0] = build_movf(aTABLAT[7:0]);
        // MOVWF temp_loc
        prog[1] = build_movwf(8'h20);  // Use data memory address 0x20 as temp
        // NOP padding
        prog[2] = build_nop();
        prog[3] = build_nop();
        run_program(prog, 4);
        value = data_mem[8'h20];
    endtask

    // Read TBLPTR from DUT by reading TBLPTRL, TBLPTRH, TBLPTRU
    task automatic read_tblptr_from_dut(output [20:0] value);
        logic [7:0] low, high, upper;
        logic [15:0] prog [];
        prog = new [9];
        // MOVF aTBLPTRL, W -> temp1
        prog[0] = build_movf(aTBLPTRL[7:0]);
        prog[1] = build_movwf(8'h21);
        // MOVF aTBLPTRH, W -> temp2
        prog[2] = build_movf(aTBLPTRH[7:0]);
        prog[3] = build_movwf(8'h22);
        // MOVF aTBLPTRU, W -> temp3
        prog[4] = build_movf(aTBLPTRU[7:0]);
        prog[5] = build_movwf(8'h23);
        // NOP padding
        prog[6] = build_nop();
        prog[7] = build_nop();
        prog[8] = build_nop();
        run_program(prog, 9);
        low   = data_mem[8'h21];
        high  = data_mem[8'h22];
        upper = data_mem[8'h23];
        value = {upper[4:0], high, low};
    endtask

    // Check TABLAT value by reading from DUT
    task automatic check_tablat_via_dut(input [7:0] expected, input string msg);
        logic [7:0] actual;
        read_tablat_from_dut(actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s: TABLAT mismatch. Expected %h, got %h",
                    msg, expected, actual);
        end
    endtask

    // Check TBLPTR value by reading from DUT
    task automatic check_tblptr_via_dut(input [20:0] expected, input string msg);
        logic [20:0] actual;
        read_tblptr_from_dut(actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s: TBLPTR mismatch. Expected %h, got %h",
                    msg, expected, actual);
        end
    endtask

    // Check instruction memory byte at address
    task automatic check_instr_byte(input [20:0] byte_addr, input [7:0] expected, input string msg);
        logic [7:0] actual;
        actual = get_instr_byte(byte_addr);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s: Instruction memory byte at %h mismatch. Expected %h, got %h",
                    msg, byte_addr, expected, actual);
        end
    endtask

    // Check instruction memory word at address
    task automatic check_instr_word(input [ISIZ-2:0] word_addr, input [15:0] expected, input string msg);
        if (instr_mem[word_addr] !== expected) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s: Instruction memory word at %h mismatch. Expected %h, got %h",
                    msg, word_addr, expected, instr_mem[word_addr]);
        end
    endtask

    // Execute a table operation by running a program that:
    // 1. Sets up TBLPTR via SFR writes
    // 2. Sets up TABLAT if needed (for writes)
    // 3. Executes the table instruction
    // 4. Reads back results
    task automatic exec_table_op(
        input [3:0] tbl_op,
        input [20:0] init_tblptr,
        input [7:0] init_tablat,
        output [7:0] result_tablat,
        output [20:0] result_tblptr
    );
        logic [15:0] prog [];
        prog = new [12];

        // Program sequence:
        // 0: MOVLW TBLPTRL low byte
        // 1: MOVWF aTBLPTRL
        // 2: MOVLW TBLPTRH high byte
        // 3: MOVWF aTBLPTRH
        // 4: MOVLW TBLPTRU upper byte
        // 5: MOVWF aTBLPTRU
        // 6: MOVLW init_tablat
        // 7: MOVWF aTABLAT
        // 8: Table instruction
        // 9: NOP
        // 10: NOP
        // 11: NOP

        prog[0] = build_movlw(init_tblptr[7:0]);
        prog[1] = build_movwf(aTBLPTRL[7:0]);
        prog[2] = build_movlw(init_tblptr[15:8]);
        prog[3] = build_movwf(aTBLPTRH[7:0]);
        prog[4] = build_movlw({3'b000, init_tblptr[20:16]});
        prog[5] = build_movwf(aTBLPTRU[7:0]);
        prog[6] = build_movlw(init_tablat);
        prog[7] = build_movwf(aTABLAT[7:0]);
        prog[8] = build_tbl_instr(tbl_op);
        prog[9] = build_nop();
        prog[10] = build_nop();
        prog[11] = build_nop();

        run_program(prog, 12);

        // Read back results
        read_tablat_from_dut(result_tablat);
        read_tblptr_from_dut(result_tblptr);
    endtask

    // Compute expected results for table operations
    function automatic void compute_expected(
        input [3:0] tbl_op,
        input [20:0] init_tblptr,
        input [7:0] init_tablat,
        output [7:0] exp_tablat,
        output [20:0] exp_tblptr
    );
        case (tbl_op)
            MXTBL_RD: begin
                exp_tablat = get_instr_byte(init_tblptr);
                exp_tblptr = init_tblptr;
            end
            MXTBL_RDINC: begin
                exp_tablat = get_instr_byte(init_tblptr);
                exp_tblptr = init_tblptr + 21'h1;
            end
            MXTBL_RDDEC: begin
                exp_tablat = get_instr_byte(init_tblptr);
                exp_tblptr = init_tblptr - 21'h1;
            end
            MXTBL_RDPRE: begin
                exp_tblptr = init_tblptr + 21'h1;
                exp_tablat = get_instr_byte(exp_tblptr);
            end
            MXTBL_WT: begin
                exp_tablat = init_tablat;
                exp_tblptr = init_tblptr;
            end
            MXTBL_WTINC: begin
                exp_tablat = init_tablat;
                exp_tblptr = init_tblptr + 21'h1;
            end
            MXTBL_WTDEC: begin
                exp_tablat = init_tablat;
                exp_tblptr = init_tblptr - 21'h1;
            end
            MXTBL_WTPRE: begin
                exp_tblptr = init_tblptr + 21'h1;
                exp_tablat = init_tablat;
            end
            default: begin
                exp_tablat = init_tablat;
                exp_tblptr = init_tblptr;
            end
        endcase
    endfunction

    // Main test sequence
    initial begin
        clk_i = 0;
        reset_dut();

        $display("Starting REQ_TABLE_OPERATIONS tests...");

        // =============================================
        // Test 1: table_read
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 1: table_read");

            // Set up program memory with known data
            instr_mem[20'h00010] = 16'hABCD;
            set_instr_byte(21'h00020, 8'hCD);  // low byte
            set_instr_byte(21'h00021, 8'hAB);  // high byte

            // Execute table read from address 0x00020
            compute_expected(MXTBL_RD, 21'h00020, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RD, 21'h00020, 8'h00, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read low byte: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read low byte: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Test odd address
            compute_expected(MXTBL_RD, 21'h00021, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RD, 21'h00021, 8'h00, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read high byte: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read high byte: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
        end

        // =============================================
        // Test 2: table_read_inc
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 2: table_read_inc");

            instr_mem[20'h00010] = 16'h1234;
            instr_mem[20'h00011] = 16'h5678;
            set_instr_byte(21'h00020, 8'h34);
            set_instr_byte(21'h00021, 8'h12);
            set_instr_byte(21'h00022, 8'h78);
            set_instr_byte(21'h00023, 8'h56);

            // First read_inc from 0x00020
            compute_expected(MXTBL_RDINC, 21'h00020, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h00020, 8'h00, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_inc first: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_inc first: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Second read_inc from incremented address
            compute_expected(MXTBL_RDINC, 21'h00021, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h00021, 8'h00, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_inc second: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_inc second: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
        end

        // =============================================
        // Test 3: table_read_dec
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 3: table_read_dec");

            instr_mem[20'h00010] = 16'h9ABC;
            instr_mem[20'h0000F] = 16'hDEF0;
            set_instr_byte(21'h00020, 8'hBC);
            set_instr_byte(21'h00021, 8'h9A);
            set_instr_byte(21'h0001E, 8'hF0);
            set_instr_byte(21'h0001F, 8'hDE);

            // First read_dec from 0x00021
            compute_expected(MXTBL_RDDEC, 21'h00021, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h00021, 8'h00, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_dec first: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_dec first: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Second read_dec from decremented address
            compute_expected(MXTBL_RDDEC, 21'h00020, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h00020, 8'h00, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_dec second: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_dec second: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
        end

        // =============================================
        // Test 4: table_read_pre
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 4: table_read_pre");

            instr_mem[20'h00010] = 16'h1122;
            instr_mem[20'h00011] = 16'h3344;
            set_instr_byte(21'h00020, 8'h22);
            set_instr_byte(21'h00021, 8'h11);
            set_instr_byte(21'h00022, 8'h44);
            set_instr_byte(21'h00023, 8'h33);

            // First read_pre from 0x00020
            compute_expected(MXTBL_RDPRE, 21'h00020, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDPRE, 21'h00020, 8'h00, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_pre first: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_pre first: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Second read_pre from incremented address
            compute_expected(MXTBL_RDPRE, 21'h00021, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDPRE, 21'h00021, 8'h00, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_pre second: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_pre second: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
        end

        // =============================================
        // Test 5: table_write
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 5: table_write");

            // Initialize program memory
            instr_mem[20'h00020] = 16'hFFFF;
            set_instr_byte(21'h00040, 8'hFF);
            set_instr_byte(21'h00041, 8'hFF);

            // Write 0x55 to low byte (address 0x00040)
            compute_expected(MXTBL_WT, 21'h00040, 8'h55, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WT, 21'h00040, 8'h55, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write low byte: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write low byte: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            // Check instruction memory was updated
            check_instr_byte(21'h00040, 8'h55, "table_write low byte memory");

            // Write 0xAA to high byte (address 0x00041)
            compute_expected(MXTBL_WT, 21'h00041, 8'hAA, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WT, 21'h00041, 8'hAA, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write high byte: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write high byte: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00041, 8'hAA, "table_write high byte memory");
            // Verify word integrity
            check_instr_word(20'h00020, 16'hAA55, "table_write full word");
        end

        // =============================================
        // Test 6: table_write_inc
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 6: table_write_inc");

            instr_mem[20'h00030] = 16'h0000;
            set_instr_byte(21'h00060, 8'h00);
            set_instr_byte(21'h00061, 8'h00);

            // Write 0x11 to low byte, post-increment
            compute_expected(MXTBL_WTINC, 21'h00060, 8'h11, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTINC, 21'h00060, 8'h11, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_inc first: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_inc first: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00060, 8'h11, "table_write_inc first memory");

            // Write 0x22 to high byte, post-increment
            compute_expected(MXTBL_WTINC, 21'h00061, 8'h22, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTINC, 21'h00061, 8'h22, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_inc second: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_inc second: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00061, 8'h22, "table_write_inc second memory");
            check_instr_word(20'h00030, 16'h2211, "table_write_inc full word");
        end

        // =============================================
        // Test 7: table_write_dec
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 7: table_write_dec");

            instr_mem[20'h00040] = 16'h0000;
            set_instr_byte(21'h00080, 8'h00);
            set_instr_byte(21'h00081, 8'h00);

            // Write 0x33 to high byte, post-decrement
            compute_expected(MXTBL_WTDEC, 21'h00081, 8'h33, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTDEC, 21'h00081, 8'h33, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_dec first: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_dec first: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00081, 8'h33, "table_write_dec first memory");

            // Write 0x44 to low byte, post-decrement
            compute_expected(MXTBL_WTDEC, 21'h00080, 8'h44, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTDEC, 21'h00080, 8'h44, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_dec second: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_dec second: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00080, 8'h44, "table_write_dec second memory");
            check_instr_word(20'h00040, 16'h3344, "table_write_dec full word");
        end

        // =============================================
        // Test 8: table_write_pre
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 8: table_write_pre");

            instr_mem[20'h00050] = 16'h0000;
            instr_mem[20'h00051] = 16'h0000;
            set_instr_byte(21'h000A0, 8'h00);
            set_instr_byte(21'h000A1, 8'h00);
            set_instr_byte(21'h000A2, 8'h00);
            set_instr_byte(21'h000A3, 8'h00);

            // Write 0x55 with pre-increment from 0x000A0
            compute_expected(MXTBL_WTPRE, 21'h000A0, 8'h55, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTPRE, 21'h000A0, 8'h55, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_pre first: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_pre first: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h000A1, 8'h55, "table_write_pre first memory");

            // Write 0x66 with pre-increment from 0x000A1
            compute_expected(MXTBL_WTPRE, 21'h000A1, 8'h66, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTPRE, 21'h000A1, 8'h66, actual_tablat, actual_tblptr);

            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_pre second: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_pre second: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h000A2, 8'h66, "table_write_pre second memory");
            check_instr_word(20'h00050, 16'h5500, "table_write_pre word 0x50");
            check_instr_word(20'h00051, 16'h0066, "table_write_pre word 0x51");
        end

        // =============================================
        // Test 9: table_pointer_inc
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 9: table_pointer_inc");

            // Test multiple increments
            compute_expected(MXTBL_RDINC, 21'h00100, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h00100, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_inc step1: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDINC, 21'h00101, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h00101, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_inc step2: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDINC, 21'h00102, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h00102, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_inc step3: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDINC, 21'h00103, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h00103, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_inc step4: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDINC, 21'h00104, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h00104, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_inc step5: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Test wrap-around at 21-bit boundary
            compute_expected(MXTBL_RDINC, 21'h1FFFFE, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h1FFFFE, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_inc near max: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDINC, 21'h1FFFFF, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h1FFFFF, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_inc wrap: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
        end

        // =============================================
        // Test 10: table_pointer_dec
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 10: table_pointer_dec");

            // Test multiple decrements
            compute_expected(MXTBL_RDDEC, 21'h00105, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h00105, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_dec step1: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDDEC, 21'h00104, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h00104, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_dec step2: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDDEC, 21'h00103, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h00103, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_dec step3: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDDEC, 21'h00102, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h00102, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_dec step4: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDDEC, 21'h00101, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h00101, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_dec step5: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Test wrap-around at zero
            compute_expected(MXTBL_RDDEC, 21'h000000, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h000000, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_dec wrap: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            compute_expected(MXTBL_RDDEC, 21'h1FFFFF, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h1FFFFF, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_dec wrap2: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
        end

        // =============================================
        // Test 11: Combined read/write sequence
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 11: Combined read/write sequence");

            // Set up program memory
            instr_mem[20'h00100] = 16'hABCD;
            instr_mem[20'h00101] = 16'h1234;
            instr_mem[20'h00102] = 16'h0000;
            set_instr_byte(21'h00200, 8'hCD);
            set_instr_byte(21'h00201, 8'hAB);
            set_instr_byte(21'h00202, 8'h34);
            set_instr_byte(21'h00203, 8'h12);
            set_instr_byte(21'h00204, 8'h00);
            set_instr_byte(21'h00205, 8'h00);

            // Read with post-increment from 0x00200
            compute_expected(MXTBL_RDINC, 21'h00200, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h00200, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined read_inc: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined read_inc: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Write with post-increment using read value (0xCD) to address 0x00201
            compute_expected(MXTBL_WTINC, 21'h00201, 8'hCD, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTINC, 21'h00201, 8'hCD, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined write_inc: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined write_inc: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00201, 8'hCD, "combined write_inc memory");

            // Read with pre-increment from 0x00202
            compute_expected(MXTBL_RDPRE, 21'h00202, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDPRE, 21'h00202, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined read_pre: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined read_pre: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Write with pre-increment from 0x00203
            compute_expected(MXTBL_WTPRE, 21'h00203, 8'hAA, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTPRE, 21'h00203, 8'hAA, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined write_pre: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined write_pre: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00204, 8'hAA, "combined write_pre memory");

            // Read with post-decrement from 0x00204
            compute_expected(MXTBL_RDDEC, 21'h00204, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDDEC, 21'h00204, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined read_dec: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined read_dec: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Write with post-decrement from 0x00203
            compute_expected(MXTBL_WTDEC, 21'h00203, 8'hBB, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTDEC, 21'h00203, 8'hBB, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined write_dec: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] combined write_dec: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00203, 8'hBB, "combined write_dec memory");
        end

        // =============================================
        // Test 12: Boundary conditions
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 12: Boundary conditions");

            // Set up memory at max address
            instr_mem[20'h0FFFF] = 16'hDEAD;
            set_instr_byte(21'h1FFFE, 8'hAD);
            set_instr_byte(21'h1FFFF, 8'hDE);
            instr_mem[20'h00000] = 16'h0000;
            set_instr_byte(21'h00000, 8'h00);
            set_instr_byte(21'h00001, 8'h00);

            // Read with post-increment at max-1
            compute_expected(MXTBL_RDINC, 21'h1FFFE, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h1FFFE, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] boundary read_inc max-1: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] boundary read_inc max-1: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Read with post-increment at max (should wrap)
            compute_expected(MXTBL_RDINC, 21'h1FFFF, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RDINC, 21'h1FFFF, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] boundary read_inc max: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] boundary read_inc max: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end

            // Write with pre-increment at max (should wrap and write to 0x00000)
            compute_expected(MXTBL_WTPRE, 21'h1FFFF, 8'hBE, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WTPRE, 21'h1FFFF, 8'hBE, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] boundary write_pre wrap: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] boundary write_pre wrap: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00000, 8'hBE, "boundary write_pre wrap memory");
        end

        // =============================================
        // Test 13: Table latch persistence
        // =============================================
        begin
            logic [7:0] actual_tablat;
            logic [20:0] actual_tblptr;
            logic [7:0] exp_tablat;
            logic [20:0] exp_tblptr;

            $display("Test 13: Table latch persistence");

            // Set up memory
            instr_mem[20'h00010] = 16'h8899;
            set_instr_byte(21'h00020, 8'h99);
            set_instr_byte(21'h00021, 8'h88);
            instr_mem[20'h00020] = 16'h0000;
            set_instr_byte(21'h00040, 8'h00);
            set_instr_byte(21'h00041, 8'h00);

            // First, do a table read to load TABLAT
            compute_expected(MXTBL_RD, 21'h00020, 8'h00, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_RD, 21'h00020, 8'h00, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] latch read: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end

            // Now do a table write using the TABLAT value that was just read
            // TABLAT should still hold 0x99
            compute_expected(MXTBL_WT, 21'h00040, 8'h99, exp_tablat, exp_tblptr);
            exec_table_op(MXTBL_WT, 21'h00040, 8'h99, actual_tablat, actual_tblptr);
            if (actual_tablat !== exp_tablat) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] latch write: TABLAT mismatch. Expected %h, got %h",
                        exp_tablat, actual_tablat);
            end
            if (actual_tblptr !== exp_tblptr) begin
                $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] latch write: TBLPTR mismatch. Expected %h, got %h",
                        exp_tblptr, actual_tblptr);
            end
            check_instr_byte(21'h00040, 8'h99, "latch persistence write memory");
        end

        $display("PASS: [REQ_TABLE_OPERATIONS]");
        $finish;
    end

endmodule
