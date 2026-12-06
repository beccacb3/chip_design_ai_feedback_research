// Testbench for REQ_INSTRUCTION_DECODE
// Verifies instruction decode logic of ae18_core through behavioral observation
module tb_REQ_INSTRUCTION_DECODE;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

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
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );

    // Special function register addresses
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;
    localparam [15:0] aTBLPTRL = 16'hFFF6;
    localparam [15:0] aTBLPTRH = 16'hFFF7;
    localparam [15:0] aTBLPTRU = 16'hFFF8;
    localparam [15:0] aTABLAT  = 16'hFFF5;
    localparam [15:0] aPRODL   = 16'hFFF3;
    localparam [15:0] aPRODH   = 16'hFFF4;
    localparam [15:0] aFSR0L   = 16'hFFE9;
    localparam [15:0] aFSR0H   = 16'hFFEA;
    localparam [15:0] aINDF0   = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0  = 16'hFFEC;

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial clk_i = 0;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] iwb_mem [0:1023];
    // Data memory model
    logic [7:0] dwb_mem [0:4095];

    // Delayed bus signals for registered response
    logic [19:0] iwb_addr_delayed;
    logic iwb_stb_delayed;
    logic [11:0] dwb_addr_delayed;
    logic dwb_stb_delayed;
    logic dwb_we_delayed;

    // Track expected WREG value
    logic [7:0] expected_wreg;

    // Initialize memories
    task automatic init_memory();
        integer i;
        for (i = 0; i < 1024; i++) iwb_mem[i] = 16'h0000;
        for (i = 0; i < 4096; i++) dwb_mem[i] = 8'h00;
    endtask

    // Instruction bus response (registered)
    always_ff @(posedge clk_i) begin
        iwb_addr_delayed <= iwb_adr_o;
        iwb_stb_delayed <= iwb_stb_o;
    end

    always_ff @(posedge clk_i) begin
        if (iwb_stb_delayed && !iwb_we_o) begin
            iwb_dat_i <= iwb_mem[iwb_addr_delayed[19:1]];
            iwb_ack_i <= 1'b1;
        end else begin
            iwb_dat_i <= 16'h0000;
            iwb_ack_i <= 1'b0;
        end
    end

    // Data bus response (registered)
    always_ff @(posedge clk_i) begin
        dwb_addr_delayed <= dwb_adr_o;
        dwb_stb_delayed <= dwb_stb_o;
        dwb_we_delayed <= dwb_we_o;
    end

    always_ff @(posedge clk_i) begin
        if (dwb_stb_delayed) begin
            if (dwb_we_delayed) begin
                dwb_mem[dwb_addr_delayed] <= dwb_dat_o;
                dwb_ack_i <= 1'b1;
                dwb_dat_i <= 8'h00;
            end else begin
                dwb_dat_i <= dwb_mem[dwb_addr_delayed];
                dwb_ack_i <= 1'b1;
            end
        end else begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end
    end

    // Reset task
    task automatic do_reset();
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'h00;
        repeat(5) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Load instruction into memory
    task automatic load_instruction(input [19:0] addr, input [15:0] instr);
        iwb_mem[addr[19:1]] = instr;
    endtask

    // Load data into memory
    task automatic load_data(input [11:0] addr, input [7:0] data);
        dwb_mem[addr] = data;
    endtask

    // Read data from memory model
    function automatic [7:0] read_data(input [11:0] addr);
        return dwb_mem[addr];
    endfunction

    // Wait for specific number of cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Wait for a data bus write to complete and verify
    task automatic wait_data_write(input [11:0] addr, input [7:0] exp_data, input string test_name);
        int timeout;
        timeout = 0;
        while (timeout < 50) begin
            @(posedge clk_i);
            if (dwb_stb_o && dwb_we_o && dwb_adr_o == addr) begin
                // Write is happening, data will be captured by memory model
                // Wait for ack cycle
                @(posedge clk_i);
                if (read_data(addr) !== exp_data) begin
                    $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: Data write mismatch at addr %h. Expected %h, got %h",
                           test_name, addr, exp_data, read_data(addr));
                end
                return;
            end
            timeout++;
        end
        $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: Timeout waiting for data write to addr %h",
               test_name, addr);
    endtask

    // Wait for a data bus read and capture value
    task automatic wait_data_read(input [11:0] addr, output logic [7:0] data, input string test_name);
        int timeout;
        timeout = 0;
        while (timeout < 50) begin
            @(posedge clk_i);
            if (dwb_stb_o && !dwb_we_o && dwb_adr_o == addr) begin
                @(posedge clk_i);
                data = dwb_dat_i;
                return;
            end
            timeout++;
        end
        $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: Timeout waiting for data read from addr %h",
               test_name, addr);
    endtask

    // Wait for instruction fetch at specific address
    task automatic wait_instr_fetch(input [19:0] addr, input string test_name);
        int timeout;
        timeout = 0;
        while (timeout < 50) begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_we_o && iwb_adr_o == addr) begin
                return;
            end
            timeout++;
        end
        $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: Timeout waiting for instruction fetch at addr %h",
               test_name, addr);
    endtask

    // Run core and let it execute instructions for N cycles
    task automatic run_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // =========================================================================
    // Test: decode_alu_add
    // ADDLW k: Adds literal k to WREG, result in WREG
    // =========================================================================
    task automatic test_decode_alu_add();
        logic [7:0] readback;
        $display("Test: decode_alu_add");
        do_reset();
        init_memory();

        // First, set WREG to a known value using MOVLW
        // MOVLW 0x10 -> WREG = 0x10
        load_instruction(20'h00000, 16'h0E10);
        // Then ADDLW 0x05 -> WREG = 0x10 + 0x05 = 0x15
        load_instruction(20'h00002, 16'h0F05);
        // Then MOVWF to a data memory location to read back WREG
        // MOVWF 0x20 -> store WREG to file register 0x20
        load_instruction(20'h00004, 16'h6E20);

        // Run enough cycles for all instructions to execute
        run_cycles(30);

        // Verify WREG was written to data memory at address 0x20
        if (read_data(12'h020) !== 8'h15) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add: ADDLW result mismatch. Expected 0x15, got %h",
                   read_data(12'h020));
        end
        $display("PASS: decode_alu_add");
    endtask

    // =========================================================================
    // Test: decode_alu_sub
    // SUBLW k: Subtracts WREG from literal k, result in WREG
    // =========================================================================
    task automatic test_decode_alu_sub();
        $display("Test: decode_alu_sub");
        do_reset();
        init_memory();

        // MOVLW 0x05 -> WREG = 0x05
        load_instruction(20'h00000, 16'h0E05);
        // SUBLW 0x10 -> WREG = 0x10 - 0x05 = 0x0B
        load_instruction(20'h00002, 16'h0C10);
        // MOVWF 0x21
        load_instruction(20'h00004, 16'h6E21);

        run_cycles(30);

        if (read_data(12'h021) !== 8'h0B) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_sub: SUBLW result mismatch. Expected 0x0B, got %h",
                   read_data(12'h021));
        end
        $display("PASS: decode_alu_sub");
    endtask

    // =========================================================================
    // Test: decode_alu_and
    // ANDLW k: WREG = WREG & k
    // =========================================================================
    task automatic test_decode_alu_and();
        $display("Test: decode_alu_and");
        do_reset();
        init_memory();

        // MOVLW 0xFF -> WREG = 0xFF
        load_instruction(20'h00000, 16'h0EFF);
        // ANDLW 0x0F -> WREG = 0xFF & 0x0F = 0x0F
        load_instruction(20'h00002, 16'h0B0F);
        // MOVWF 0x22
        load_instruction(20'h00004, 16'h6E22);

        run_cycles(30);

        if (read_data(12'h022) !== 8'h0F) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_and: ANDLW result mismatch. Expected 0x0F, got %h",
                   read_data(12'h022));
        end
        $display("PASS: decode_alu_and");
    endtask

    // =========================================================================
    // Test: decode_alu_xor
    // XORLW k: WREG = WREG ^ k
    // =========================================================================
    task automatic test_decode_alu_xor();
        $display("Test: decode_alu_xor");
        do_reset();
        init_memory();

        // MOVLW 0xAA -> WREG = 0xAA
        load_instruction(20'h00000, 16'h0EAA);
        // XORLW 0x55 -> WREG = 0xAA ^ 0x55 = 0xFF
        load_instruction(20'h00002, 16'h0A55);
        // MOVWF 0x23
        load_instruction(20'h00004, 16'h6E23);

        run_cycles(30);

        if (read_data(12'h023) !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_xor: XORLW result mismatch. Expected 0xFF, got %h",
                   read_data(12'h023));
        end
        $display("PASS: decode_alu_xor");
    endtask

    // =========================================================================
    // Test: decode_branch
    // BZ k: Branch if Zero flag is set
    // =========================================================================
    task automatic test_decode_branch();
        logic [19:0] branch_target;
        $display("Test: decode_branch");
        do_reset();
        init_memory();

        // Set Z flag by loading 0x00 into WREG (MOVLW 0x00 sets Z=1)
        // MOVLW 0x00
        load_instruction(20'h00000, 16'h0E00);
        // BZ 0x06 -> branch to address 0x0006 if Z=1
        load_instruction(20'h00002, 16'hE006);
        // If branch NOT taken, we'd hit this NOP
        load_instruction(20'h00004, 16'h0000);
        // Target of branch: MOVLW 0x42
        load_instruction(20'h00006, 16'h0E42);
        // MOVWF 0x30
        load_instruction(20'h00008, 16'h6E30);

        run_cycles(40);

        // If branch was taken, 0x30 should contain 0x42
        if (read_data(12'h030) !== 8'h42) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_branch: Branch not taken or wrong target. Expected 0x42 at 0x30, got %h",
                   read_data(12'h030));
        end
        $display("PASS: decode_branch");
    endtask

    // =========================================================================
    // Test: decode_call
    // CALL k: Call subroutine, pushes return address
    // =========================================================================
    task automatic test_decode_call();
        $display("Test: decode_call");
        do_reset();
        init_memory();

        // At address 0: CALL 0x0008 (two-word instruction)
        load_instruction(20'h00000, 16'hEC08);
        load_instruction(20'h00002, 16'hF000);
        // Address 4: NOP (should be skipped if call works)
        load_instruction(20'h00004, 16'h0000);
        // Address 6: NOP
        load_instruction(20'h00006, 16'h0000);
        // Address 8 (subroutine): MOVLW 0x77
        load_instruction(20'h00008, 16'h0E77);
        // MOVWF 0x40
        load_instruction(20'h0000A, 16'h6E40);
        // RETURN
        load_instruction(20'h0000C, 16'h0012);
        // Address E (return point): MOVLW 0x88
        load_instruction(20'h0000E, 16'h0E88);
        // MOVWF 0x41
        load_instruction(20'h00010, 16'h6E41);

        run_cycles(60);

        // Verify subroutine executed: 0x40 should be 0x77
        if (read_data(12'h040) !== 8'h77) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_call: Subroutine not executed. Expected 0x77 at 0x40, got %h",
                   read_data(12'h040));
        end
        // Verify return worked: 0x41 should be 0x88
        if (read_data(12'h041) !== 8'h88) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_call: Return not executed. Expected 0x88 at 0x41, got %h",
                   read_data(12'h041));
        end
        $display("PASS: decode_call");
    endtask

    // =========================================================================
    // Test: decode_movlw
    // MOVLW k: WREG = k (no status flags affected)
    // =========================================================================
    task automatic test_decode_movlw();
        $display("Test: decode_movlw");
        do_reset();
        init_memory();

        // MOVLW 0x42
        load_instruction(20'h00000, 16'h0E42);
        // MOVWF 0x50
        load_instruction(20'h00002, 16'h6E50);

        run_cycles(20);

        if (read_data(12'h050) !== 8'h42) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_movlw: MOVLW result mismatch. Expected 0x42, got %h",
                   read_data(12'h050));
        end
        $display("PASS: decode_movlw");
    endtask

    // =========================================================================
    // Test: decode_table_op
    // TBLRD*: Table read, loads TABLAT from program memory
    // =========================================================================
    task automatic test_decode_table_op();
        $display("Test: decode_table_op");
        do_reset();
        init_memory();

        // Set TBLPTR to point to address 0x0100 in program memory
        // MOVLW 0x00 -> WREG
        load_instruction(20'h00000, 16'h0E00);
        // MOVWF TBLPTRL (0xFFF6)
        load_instruction(20'h00002, 16'h6EF6);
        // MOVLW 0x01 -> WREG
        load_instruction(20'h00004, 16'h0E01);
        // MOVWF TBLPTRH (0xFFF7)
        load_instruction(20'h00006, 16'h6EF7);
        // MOVLW 0x00 -> WREG
        load_instruction(20'h00008, 16'h0E00);
        // MOVWF TBLPTRU (0xFFF8)
        load_instruction(20'h0000A, 16'h6EF8);

        // Put known data at program memory 0x0100
        load_instruction(20'h00100, 16'h0A5A);

        // TBLRD* (0x0008)
        load_instruction(20'h0000C, 16'h0008);
        // Now TABLAT should contain 0x5A (low byte of 0x0A5A)
        // MOVF TABLAT,0 -> WREG = TABLAT
        // MOVF 0xFFF5,0 -> opcode: 0101 0000 1111 0101 = 0x50F5
        load_instruction(20'h0000E, 16'h50F5);
        // MOVWF 0x60
        load_instruction(20'h00010, 16'h6E60);

        run_cycles(60);

        if (read_data(12'h060) !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op: TBLRD result mismatch. Expected 0x5A, got %h",
                   read_data(12'h060));
        end
        $display("PASS: decode_table_op");
    endtask

    // =========================================================================
    // Test: decode_alu_add_file
    // ADDWF f,d: Add WREG to file register f
    // =========================================================================
    task automatic test_decode_alu_add_file();
        $display("Test: decode_alu_add_file");
        do_reset();
        init_memory();

        // Initialize file register 0x70 with 0x20
        load_data(12'h070, 8'h20);
        // MOVLW 0x10 -> WREG = 0x10
        load_instruction(20'h00000, 16'h0E10);
        // ADDWF 0x70,1 -> file[0x70] = file[0x70] + WREG = 0x20 + 0x10 = 0x30
        // ADDWF f,1: opcode 0010 011f ffff ffff -> 0x2670
        load_instruction(20'h00002, 16'h2670);

        run_cycles(20);

        if (read_data(12'h070) !== 8'h30) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add_file: ADDWF result mismatch. Expected 0x30, got %h",
                   read_data(12'h070));
        end
        $display("PASS: decode_alu_add_file");
    endtask

    // =========================================================================
    // Test: decode_skip
    // INCFSZ f,d: Increment f, skip next instruction if result is 0
    // =========================================================================
    task automatic test_decode_skip();
        $display("Test: decode_skip");
        do_reset();
        init_memory();

        // Initialize file register 0x71 with 0xFF
        load_data(12'h071, 8'hFF);
        // INCFSZ 0x71,1 -> file[0x71] = 0xFF + 1 = 0x00, skip next
        // INCFSZ f,1: opcode 0011 111f ffff ffff -> 0x3E71
        load_instruction(20'h00000, 16'h3E71);
        // This instruction should be SKIPPED (NOP here)
        load_instruction(20'h00002, 16'h0000);
        // This instruction executes: MOVLW 0x99
        load_instruction(20'h00004, 16'h0E99);
        // MOVWF 0x72
        load_instruction(20'h00006, 16'h6E72);

        run_cycles(30);

        // Verify file was incremented to 0x00
        if (read_data(12'h071) !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_skip: INCFSZ result mismatch. Expected 0x00, got %h",
                   read_data(12'h071));
        end
        // Verify skip happened: 0x72 should be 0x99 (not overwritten by skipped instruction)
        if (read_data(12'h072) !== 8'h99) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_skip: Skip not executed. Expected 0x99 at 0x72, got %h",
                   read_data(12'h072));
        end
        $display("PASS: decode_skip");
    endtask

    // =========================================================================
    // Test: decode_return
    // RETURN: Pop stack and return to caller
    // =========================================================================
    task automatic test_decode_return();
        $display("Test: decode_return");
        do_reset();
        init_memory();

        // Set up a call and return sequence
        // CALL 0x0006
        load_instruction(20'h00000, 16'hEC06);
        load_instruction(20'h00002, 16'hF000);
        // Address 4: MOVLW 0xBB (should execute after return)
        load_instruction(20'h00004, 16'h0EBB);
        // Address 6 (subroutine): RETURN
        load_instruction(20'h00006, 16'h0012);
        // Address 8: MOVWF 0x80 (should execute after return)
        load_instruction(20'h00008, 16'h6E80);

        run_cycles(50);

        // Verify return executed and we continued at address 4
        if (read_data(12'h080) !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_return: Return sequence failed. Expected 0xBB at 0x80, got %h",
                   read_data(12'h080));
        end
        $display("PASS: decode_return");
    endtask

    // =========================================================================
    // Test: decode_alu_add_dest_wreg
    // ADDWF f,0: Add WREG to file, result in WREG
    // =========================================================================
    task automatic test_decode_alu_add_dest_wreg();
        $display("Test: decode_alu_add_dest_wreg");
        do_reset();
        init_memory();

        // Initialize file register 0x73 with 0x30
        load_data(12'h073, 8'h30);
        // MOVLW 0x10 -> WREG = 0x10
        load_instruction(20'h00000, 16'h0E10);
        // ADDWF 0x73,0 -> WREG = file[0x73] + WREG = 0x30 + 0x10 = 0x40
        // ADDWF f,0: opcode 0010 010f ffff ffff -> 0x2473
        load_instruction(20'h00002, 16'h2473);
        // MOVWF 0x74
        load_instruction(20'h00004, 16'h6E74);

        run_cycles(25);

        if (read_data(12'h074) !== 8'h40) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add_dest_wreg: ADDWF dest WREG mismatch. Expected 0x40, got %h",
                   read_data(12'h074));
        end
        $display("PASS: decode_alu_add_dest_wreg");
    endtask

    // =========================================================================
    // Test: decode_branch_not_taken
    // BNZ k: Branch if Zero flag is NOT set (should not branch when Z=1)
    // =========================================================================
    task automatic test_decode_branch_not_taken();
        $display("Test: decode_branch_not_taken");
        do_reset();
        init_memory();

        // Set Z flag by loading 0x00 into WREG
        load_instruction(20'h00000, 16'h0E00);
        // BNZ 0x06 -> should NOT branch because Z=1
        load_instruction(20'h00002, 16'hE106);
        // This should execute: MOVLW 0x55
        load_instruction(20'h00004, 16'h0E55);
        // MOVWF 0x75
        load_instruction(20'h00006, 16'h6E75);
        // Target (should be skipped): MOVLW 0xAA
        load_instruction(20'h00008, 16'h0EAA);

        run_cycles(30);

        if (read_data(12'h075) !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_branch_not_taken: Branch incorrectly taken. Expected 0x55 at 0x75, got %h",
                   read_data(12'h075));
        end
        $display("PASS: decode_branch_not_taken");
    endtask

    // =========================================================================
    // Test: decode_table_op_write
    // TBLWT*: Table write
    // =========================================================================
    task automatic test_decode_table_op_write();
        $display("Test: decode_table_op_write");
        do_reset();
        init_memory();

        // Set TBLPTR to point to address 0x0200
        load_instruction(20'h00000, 16'h0E00);
        load_instruction(20'h00002, 16'h6EF6);
        load_instruction(20'h00004, 16'h0E02);
        load_instruction(20'h00006, 16'h6EF7);
        load_instruction(20'h00008, 16'h0E00);
        load_instruction(20'h0000A, 16'h6EF8);

        // Load TABLAT with 0x3C
        load_instruction(20'h0000C, 16'h0E3C);
        // MOVWF TABLAT (0xFFF5)
        load_instruction(20'h0000E, 16'h6EF5);

        // TBLWT* (0x000C) - write TABLAT to program memory
        load_instruction(20'h00010, 16'h000C);

        run_cycles(60);

        // Verify program memory at 0x0200 was written
        if (iwb_mem[20'h00200[19:1]] !== 16'h003C) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op_write: TBLWT failed. Expected 0x003C at 0x0200, got %h",
                   iwb_mem[20'h00200[19:1]]);
        end
        $display("PASS: decode_table_op_write");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("Starting REQ_INSTRUCTION_DECODE tests...");

        // Run all required scenario tests
        test_decode_alu_add();
        test_decode_alu_sub();
        test_decode_alu_and();
        test_decode_alu_xor();
        test_decode_branch();
        test_decode_call();
        test_decode_movlw();
        test_decode_table_op();

        // Additional corner case tests
        test_decode_alu_add_file();
        test_decode_skip();
        test_decode_return();
        test_decode_alu_add_dest_wreg();
        test_decode_branch_not_taken();
        test_decode_table_op_write();

        $display("PASS: [REQ_INSTRUCTION_DECODE]");
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
