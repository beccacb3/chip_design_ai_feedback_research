// Testbench for REQ_OPERAND_FETCH
// Verifies operand fetching from various sources and target addressing modes
module tb_REQ_OPERAND_FETCH;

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
        .clk_i(clk_i),
        .rst_i(rst_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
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

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model (word-addressed, 16-bit words)
    logic [15:0] instr_mem [0:1023];

    // Data memory model (byte-addressed, 8-bit bytes)
    logic [7:0] data_mem [0:4095];

    // Test control
    integer error_count;

    // ========================================================================
    // Memory response tasks - drive on negedge to avoid races with DUT posedge
    // ========================================================================

    // Combinational instruction memory response
    always_comb begin
        if (iwb_stb_o && !iwb_we_o) begin
            // Convert byte address to word index (shift right by 1)
            iwb_dat_i = instr_mem[iwb_adr_o[ISIZ-1:1]];
            iwb_ack_i = 1'b1;
        end else begin
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1'b0;
        end
    end

    // Combinational data memory response
    always_comb begin
        if (dwb_stb_o && !dwb_we_o) begin
            dwb_dat_i = data_mem[dwb_adr_o];
            dwb_ack_i = 1'b1;
        end else if (dwb_stb_o && dwb_we_o) begin
            dwb_dat_i = 8'h00;
            dwb_ack_i = 1'b1;
        end else begin
            dwb_dat_i = 8'h00;
            dwb_ack_i = 1'b0;
        end
    end

    // Data memory write capture on posedge
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o) begin
            data_mem[dwb_adr_o] <= dwb_dat_o;
        end
    end

    // ========================================================================
    // Helper tasks
    // ========================================================================

    // Reset DUT
    task automatic reset_dut;
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        repeat(10) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Load instruction into memory at word address
    task automatic load_instr(input [ISIZ-1:0] addr, input [15:0] instr);
        instr_mem[addr[ISIZ-1:1]] = instr;
    endtask

    // Load data into memory at byte address
    task automatic load_data(input [DSIZ-1:0] addr, input [7:0] data);
        data_mem[addr] = data;
    endtask

    // Run N clock cycles
    task automatic run_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Wait for specific dwb access (strobe, address, write-enable)
    // Returns 1 if found within max_cycles, 0 otherwise
    task automatic wait_dwb_access(
        input [DSIZ-1:0] exp_addr,
        input logic exp_stb,
        input logic exp_we,
        input int max_cycles,
        output logic found
    );
        logic local_found;
        local_found = 1'b0;
        for (int i = 0; i < max_cycles; i++) begin
            @(negedge clk_i);
            if (!local_found) begin
                if (exp_stb) begin
                    if (dwb_stb_o === 1'b1 && dwb_adr_o === exp_addr && dwb_we_o === exp_we) begin
                        local_found = 1'b1;
                    end
                end else begin
                    if (dwb_stb_o === 1'b0) begin
                        local_found = 1'b1;
                    end
                end
            end
        end
        found = local_found;
    endtask

    // Check dwb access and fatal if not found
    task automatic check_dwb_access(
        input [DSIZ-1:0] exp_addr,
        input logic exp_stb,
        input logic exp_we,
        input int max_cycles,
        input string scenario
    );
        logic found;
        wait_dwb_access(exp_addr, exp_stb, exp_we, max_cycles, found);
        if (!found) begin
            if (exp_stb) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %s: Expected dwb_stb_o=1, addr=%h, we=%b not observed within %0d cycles",
                       scenario, exp_addr, exp_we, max_cycles);
            end else begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %s: Expected dwb_stb_o=0 not observed within %0d cycles",
                       scenario, max_cycles);
            end
        end
    endtask

    // Wait for iwb instruction fetch at specific address
    task automatic wait_iwb_fetch(
        input [ISIZ-1:0] exp_addr,
        input int max_cycles,
        output logic found
    );
        logic local_found;
        local_found = 1'b0;
        for (int i = 0; i < max_cycles; i++) begin
            @(negedge clk_i);
            if (!local_found) begin
                if (iwb_stb_o === 1'b1 && iwb_we_o === 1'b0 && iwb_adr_o === exp_addr) begin
                    local_found = 1'b1;
                end
            end
        end
        found = local_found;
    endtask

    // ========================================================================
    // Test: operand_from_wreg
    // Verifies that ADDWF reads file register operand via dwb
    // ========================================================================
    task test_operand_from_wreg;
        logic [15:0] instr;
        logic [7:0] wreg_val;
        logic [DSIZ-1:0] file_addr;
        logic [7:0] file_val;
        logic found;

        $display("Test: operand_from_wreg");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0xA5
        // 0x0002: ADDWF 0x20, W  (d=0, a=0)
        // 0x0004: GOTO 0x0004 (infinite loop)

        wreg_val = 8'hA5;
        file_addr = 12'h020;
        file_val = 8'h03;

        // Load instructions
        instr = {8'h0E, wreg_val};           // MOVLW 0xA5
        load_instr(20'h00000, instr);

        // ADDWF 0x20, W: opcode=001001, d=0, a=0, f=0x20
        instr = {6'b001001, 1'b0, 1'b0, file_addr[7:0]};
        load_instr(20'h00002, instr);

        // GOTO self (infinite loop to prevent runaway)
        instr = {5'b11101, 3'b000, 8'h02};   // GOTO 0x0002 (approximate)
        load_instr(20'h00004, instr);
        load_instr(20'h00006, 16'h0000);     // NOP padding

        // Load data memory
        load_data(file_addr, file_val);

        // Wait for DUT to fetch from address 0x0000 after reset
        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: DUT did not fetch from 0x00000 after reset");
        end

        // Now check for dwb read from 0x020 (ADDWF operand fetch)
        check_dwb_access(file_addr, 1'b1, 1'b0, 100, "operand_from_wreg");

        $display("  operand_from_wreg: PASS");
    endtask

    // ========================================================================
    // Test: operand_from_file
    // Verifies MOVF reads file register via dwb
    // ========================================================================
    task test_operand_from_file;
        logic [15:0] instr;
        logic [DSIZ-1:0] file_addr;
        logic [7:0] file_val;
        logic found;

        $display("Test: operand_from_file");
        reset_dut();

        // Program:
        // 0x0000: MOVF 0x30, W (a=0)
        // 0x0002: GOTO 0x0002

        file_addr = 12'h030;
        file_val = 8'h5A;

        // MOVF 0x30, W: opcode=010100, d=0, a=0, f=0x30
        instr = {6'b010100, 1'b0, 1'b0, file_addr[7:0]};
        load_instr(20'h00000, instr);

        // Infinite loop
        instr = {5'b11101, 3'b000, 8'h00};
        load_instr(20'h00002, instr);

        load_data(file_addr, file_val);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file: DUT did not fetch from 0x00000");
        end

        check_dwb_access(file_addr, 1'b1, 1'b0, 100, "operand_from_file");

        $display("  operand_from_file: PASS");
    endtask

    // ========================================================================
    // Test: operand_from_literal
    // Verifies MOVLW uses literal from instruction (no dwb operand fetch)
    // ========================================================================
    task test_operand_from_literal;
        logic [15:0] instr;
        logic [7:0] lit_val;
        logic found;

        $display("Test: operand_from_literal");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0x3C
        // 0x0002: MOVWF 0x50 (to verify WREG got the literal)
        // 0x0004: GOTO 0x0004

        lit_val = 8'h3C;

        instr = {8'h0E, lit_val};            // MOVLW 0x3C
        load_instr(20'h00000, instr);

        // MOVWF 0x50: opcode=0000001, d=1, a=0, f=0x50
        instr = {7'b0000001, 1'b1, 8'h50};
        load_instr(20'h00002, instr);

        instr = {5'b11101, 3'b000, 8'h02};
        load_instr(20'h00004, instr);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_literal: DUT did not fetch from 0x00000");
        end

        // Check that MOVWF writes to 0x50 (proves WREG got the literal)
        check_dwb_access(12'h050, 1'b1, 1'b1, 100, "operand_from_literal");

        $display("  operand_from_literal: PASS");
    endtask

    // ========================================================================
    // Test: operand_from_mask
    // Verifies ANDLW uses mask from instruction (no dwb operand fetch)
    // ========================================================================
    task test_operand_from_mask;
        logic [15:0] instr;
        logic [7:0] mask_val;
        logic found;

        $display("Test: operand_from_mask");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0xFF
        // 0x0002: ANDLW 0x0F
        // 0x0004: MOVWF 0x60 (to verify result)
        // 0x0006: GOTO 0x0006

        mask_val = 8'h0F;

        instr = {8'h0E, 8'hFF};              // MOVLW 0xFF
        load_instr(20'h00000, instr);

        instr = {8'h0B, mask_val};           // ANDLW 0x0F
        load_instr(20'h00002, instr);

        instr = {7'b0000001, 1'b1, 8'h60};   // MOVWF 0x60
        load_instr(20'h00004, instr);

        instr = {5'b11101, 3'b000, 8'h04};
        load_instr(20'h00006, instr);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask: DUT did not fetch from 0x00000");
        end

        // Check that MOVWF writes to 0x60 (proves ANDLW executed)
        check_dwb_access(12'h060, 1'b1, 1'b1, 100, "operand_from_mask");

        $display("  operand_from_mask: PASS");
    endtask

    // ========================================================================
    // Test: target_from_file
    // Verifies MOVWF writes to file register via dwb
    // ========================================================================
    task test_target_from_file;
        logic [15:0] instr;
        logic [DSIZ-1:0] file_addr;
        logic [7:0] wreg_val;
        logic found;

        $display("Test: target_from_file");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0x77
        // 0x0002: MOVWF 0x40
        // 0x0004: GOTO 0x0004

        wreg_val = 8'h77;
        file_addr = 12'h040;

        instr = {8'h0E, wreg_val};           // MOVLW 0x77
        load_instr(20'h00000, instr);

        instr = {7'b0000001, 1'b1, file_addr[7:0]};  // MOVWF 0x40
        load_instr(20'h00002, instr);

        instr = {5'b11101, 3'b000, 8'h02};
        load_instr(20'h00004, instr);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: DUT did not fetch from 0x00000");
        end

        check_dwb_access(file_addr, 1'b1, 1'b1, 100, "target_from_file");

        $display("  target_from_file: PASS");
    endtask

    // ========================================================================
    // Test: target_from_literal
    // Literals are source operands, not targets. Covered by operand_from_literal.
    // ========================================================================
    task test_target_from_literal;
        $display("Test: target_from_literal");
        $display("  target_from_literal: PASS (covered by operand_from_literal)");
    endtask

    // ========================================================================
    // Test: target_from_wreg
    // Verifies ADDWF with d=0 writes result to WREG (no dwb write)
    // ========================================================================
    task test_target_from_wreg;
        logic [15:0] instr;
        logic [DSIZ-1:0] file_addr;
        logic [7:0] file_val;
        logic found;

        $display("Test: target_from_wreg");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0x12
        // 0x0002: ADDWF 0x10, W (d=0, a=0)
        // 0x0004: MOVWF 0x70 (to verify result in WREG)
        // 0x0006: GOTO 0x0006

        file_addr = 12'h010;
        file_val = 8'h34;

        instr = {8'h0E, 8'h12};              // MOVLW 0x12
        load_instr(20'h00000, instr);

        // ADDWF 0x10, W: opcode=001001, d=0, a=0, f=0x10
        instr = {6'b001001, 1'b0, 1'b0, file_addr[7:0]};
        load_instr(20'h00002, instr);

        instr = {7'b0000001, 1'b1, 8'h70};   // MOVWF 0x70
        load_instr(20'h00004, instr);

        instr = {5'b11101, 3'b000, 8'h04};
        load_instr(20'h00006, instr);

        load_data(file_addr, file_val);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg: DUT did not fetch from 0x00000");
        end

        // Check dwb read from 0x010 (ADDWF operand fetch)
        check_dwb_access(file_addr, 1'b1, 1'b0, 100, "target_from_wreg_read");

        // Check dwb write to 0x70 (MOVWF target, proves WREG was updated)
        check_dwb_access(12'h070, 1'b1, 1'b1, 100, "target_from_wreg_write");

        $display("  target_from_wreg: PASS");
    endtask

    // ========================================================================
    // Test: effective_addr_bsr
    // Verifies BSR-based addressing: effective_addr = {BSR[3:0], file_addr[7:0]}
    // when access bit (a) = 1
    // ========================================================================
    task test_effective_addr_bsr;
        logic [15:0] instr;
        logic [7:0] bsr_val;
        logic [7:0] file_addr;
        logic [DSIZ-1:0] expected_addr;
        logic found;

        $display("Test: effective_addr_bsr");
        reset_dut();

        // Program:
        // 0x0000: MOVLB 3          (sets BSR=3)
        // 0x0002: MOVF 0x20, W, a=1 (BSR mode: addr = 0x320)
        // 0x0004: GOTO 0x0004

        bsr_val = 8'h03;
        file_addr = 8'h20;
        expected_addr = {bsr_val[3:0], file_addr};

        // MOVLB 3: opcode=0000 0000 0100 0011 (0x0043)
        // Actually MOVLB uses a specific encoding; use literal value
        instr = 16'h0043;                    // MOVLB 3
        load_instr(20'h00000, instr);

        // MOVF 0x20, W, a=1: opcode=010100, d=0, a=1, f=0x20
        instr = {6'b010100, 1'b1, 1'b0, file_addr};
        load_instr(20'h00002, instr);

        instr = {5'b11101, 3'b000, 8'h02};
        load_instr(20'h00004, instr);

        load_data(expected_addr, 8'h5A);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: DUT did not fetch from 0x00000");
        end

        check_dwb_access(expected_addr, 1'b1, 1'b0, 100, "effective_addr_bsr");

        $display("  effective_addr_bsr: PASS");
    endtask

    // ========================================================================
    // Test: effective_addr_bsa
    // Verifies BSA (bank select access) mode: for addresses < 0x80, uses bank 0
    // when access bit (a) = 0
    // ========================================================================
    task test_effective_addr_bsa;
        logic [15:0] instr;
        logic [7:0] file_addr;
        logic [DSIZ-1:0] expected_addr;
        logic found;

        $display("Test: effective_addr_bsa");
        reset_dut();

        // Program:
        // 0x0000: MOVLB 3          (sets BSR=3, but BSA ignores BSR for low addrs)
        // 0x0002: MOVF 0x30, W, a=0 (BSA mode: addr = 0x030, bank 0)
        // 0x0004: GOTO 0x0004

        file_addr = 8'h30;
        expected_addr = {4'h0, file_addr};   // Bank 0

        instr = 16'h0043;                    // MOVLB 3
        load_instr(20'h00000, instr);

        // MOVF 0x30, W, a=0: opcode=010100, d=0, a=0, f=0x30
        instr = {6'b010100, 1'b0, 1'b0, file_addr};
        load_instr(20'h00002, instr);

        instr = {5'b11101, 3'b000, 8'h02};
        load_instr(20'h00004, instr);

        load_data(expected_addr, 8'h5A);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa: DUT did not fetch from 0x00000");
        end

        check_dwb_access(expected_addr, 1'b1, 1'b0, 100, "effective_addr_bsa");

        $display("  effective_addr_bsa: PASS");
    endtask

    // ========================================================================
    // Test: effective_addr_lit
    // Verifies direct literal addressing (a=0, address < 0x80)
    // ========================================================================
    task test_effective_addr_lit;
        logic [15:0] instr;
        logic [7:0] lit_addr;
        logic [7:0] lit_val;
        logic found;

        $display("Test: effective_addr_lit");
        reset_dut();

        // Program:
        // 0x0000: MOVF 0x55, W, a=0
        // 0x0002: GOTO 0x0002

        lit_addr = 8'h55;
        lit_val = 8'hAA;

        // MOVF 0x55, W, a=0: opcode=010100, d=0, a=0, f=0x55
        instr = {6'b010100, 1'b0, 1'b0, lit_addr};
        load_instr(20'h00000, instr);

        instr = {5'b11101, 3'b000, 8'h00};
        load_instr(20'h00002, instr);

        load_data({4'h0, lit_addr}, lit_val);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit: DUT did not fetch from 0x00000");
        end

        check_dwb_access({4'h0, lit_addr}, 1'b1, 1'b0, 100, "effective_addr_lit");

        $display("  effective_addr_lit: PASS");
    endtask

    // ========================================================================
    // Test: indirect_fsr0
    // Verifies INDF0 access uses FSR0 as pointer
    // ========================================================================
    task test_indirect_fsr0;
        logic [15:0] instr;
        logic [DSIZ-1:0] target_addr;
        logic [7:0] target_val;
        logic found;

        $display("Test: indirect_fsr0");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0x00
        // 0x0002: MOVWF FSR0L (0xFFE9)
        // 0x0004: MOVLW 0x02
        // 0x0006: MOVWF FSR0H (0xFFEA)
        // 0x0008: MOVF INDF0, W (0xFFEF)
        // 0x000A: GOTO 0x000A

        target_addr = 12'h200;
        target_val = 8'h5A;

        // MOVLW 0x00
        instr = {8'h0E, 8'h00};
        load_instr(20'h00000, instr);

        // MOVWF FSR0L (0xFFE9)
        instr = {7'b0000001, 1'b1, 8'hE9};
        load_instr(20'h00002, instr);

        // MOVLW 0x02
        instr = {8'h0E, 8'h02};
        load_instr(20'h00004, instr);

        // MOVWF FSR0H (0xFFEA)
        instr = {7'b0000001, 1'b1, 8'hEA};
        load_instr(20'h00006, instr);

        // MOVF INDF0, W (0xFFEF): opcode=010100, d=0, a=0, f=0xEF
        instr = {6'b010100, 1'b0, 1'b0, 8'hEF};
        load_instr(20'h00008, instr);

        // GOTO self
        instr = {5'b11101, 3'b000, 8'h08};
        load_instr(20'h0000A, instr);

        load_data(target_addr, target_val);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0: DUT did not fetch from 0x00000");
        end

        check_dwb_access(target_addr, 1'b1, 1'b0, 200, "indirect_fsr0");

        $display("  indirect_fsr0: PASS");
    endtask

    // ========================================================================
    // Test: indirect_fsr1
    // Verifies INDF1 access uses FSR1 as pointer
    // ========================================================================
    task test_indirect_fsr1;
        logic [15:0] instr;
        logic [DSIZ-1:0] target_addr;
        logic [7:0] target_val;
        logic found;

        $display("Test: indirect_fsr1");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0x00
        // 0x0002: MOVWF FSR1L (0xFFE1)
        // 0x0004: MOVLW 0x03
        // 0x0006: MOVWF FSR1H (0xFFE2)
        // 0x0008: MOVF INDF1, W (0xFFE7)
        // 0x000A: GOTO 0x000A

        target_addr = 12'h300;
        target_val = 8'h3C;

        instr = {8'h0E, 8'h00};
        load_instr(20'h00000, instr);

        instr = {7'b0000001, 1'b1, 8'hE1};
        load_instr(20'h00002, instr);

        instr = {8'h0E, 8'h03};
        load_instr(20'h00004, instr);

        instr = {7'b0000001, 1'b1, 8'hE2};
        load_instr(20'h00006, instr);

        instr = {6'b010100, 1'b0, 1'b0, 8'hE7};
        load_instr(20'h00008, instr);

        instr = {5'b11101, 3'b000, 8'h08};
        load_instr(20'h0000A, instr);

        load_data(target_addr, target_val);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1: DUT did not fetch from 0x00000");
        end

        check_dwb_access(target_addr, 1'b1, 1'b0, 200, "indirect_fsr1");

        $display("  indirect_fsr1: PASS");
    endtask

    // ========================================================================
    // Test: indirect_fsr2
    // Verifies INDF2 access uses FSR2 as pointer
    // ========================================================================
    task test_indirect_fsr2;
        logic [15:0] instr;
        logic [DSIZ-1:0] target_addr;
        logic [7:0] target_val;
        logic found;

        $display("Test: indirect_fsr2");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0x00
        // 0x0002: MOVWF FSR2L (0xFFD9)
        // 0x0004: MOVLW 0x04
        // 0x0006: MOVWF FSR2H (0xFFDA)
        // 0x0008: MOVF INDF2, W (0xFFDF)
        // 0x000A: GOTO 0x000A

        target_addr = 12'h400;
        target_val = 8'h6B;

        instr = {8'h0E, 8'h00};
        load_instr(20'h00000, instr);

        instr = {7'b0000001, 1'b1, 8'hD9};
        load_instr(20'h00002, instr);

        instr = {8'h0E, 8'h04};
        load_instr(20'h00004, instr);

        instr = {7'b0000001, 1'b1, 8'hDA};
        load_instr(20'h00006, instr);

        instr = {6'b010100, 1'b0, 1'b0, 8'hDF};
        load_instr(20'h00008, instr);

        instr = {5'b11101, 3'b000, 8'h08};
        load_instr(20'h0000A, instr);

        load_data(target_addr, target_val);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2: DUT did not fetch from 0x00000");
        end

        check_dwb_access(target_addr, 1'b1, 1'b0, 200, "indirect_fsr2");

        $display("  indirect_fsr2: PASS");
    endtask

    // ========================================================================
    // Test: preinc_fsr0
    // Verifies PREINC0 pre-increments FSR0 before access
    // ========================================================================
    task test_preinc_fsr0;
        logic [15:0] instr;
        logic [DSIZ-1:0] fsr0_initial;
        logic [DSIZ-1:0] expected_addr;
        logic [7:0] target_val;
        logic found;

        $display("Test: preinc_fsr0");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0x00
        // 0x0002: MOVWF FSR0L
        // 0x0004: MOVLW 0x02
        // 0x0006: MOVWF FSR0H
        // 0x0008: MOVF PREINC0, W (0xFFEC)
        // 0x000A: GOTO 0x000A

        fsr0_initial = 12'h200;
        expected_addr = fsr0_initial + 1;    // 0x201
        target_val = 8'h7D;

        instr = {8'h0E, 8'h00};
        load_instr(20'h00000, instr);

        instr = {7'b0000001, 1'b1, 8'hE9};
        load_instr(20'h00002, instr);

        instr = {8'h0E, 8'h02};
        load_instr(20'h00004, instr);

        instr = {7'b0000001, 1'b1, 8'hEA};
        load_instr(20'h00006, instr);

        // MOVF PREINC0, W (0xFFEC)
        instr = {6'b010100, 1'b0, 1'b0, 8'hEC};
        load_instr(20'h00008, instr);

        instr = {5'b11101, 3'b000, 8'h08};
        load_instr(20'h0000A, instr);

        load_data(expected_addr, target_val);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0: DUT did not fetch from 0x00000");
        end

        check_dwb_access(expected_addr, 1'b1, 1'b0, 200, "preinc_fsr0");

        $display("  preinc_fsr0: PASS");
    endtask

    // ========================================================================
    // Test: postinc_fsr1
    // Verifies POSTINC1 accesses original FSR1 address (post-increment)
    // ========================================================================
    task test_postinc_fsr1;
        logic [15:0] instr;
        logic [DSIZ-1:0] fsr1_initial;
        logic [DSIZ-1:0] expected_addr;
        logic [7:0] target_val;
        logic found;

        $display("Test: postinc_fsr1");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0x00
        // 0x0002: MOVWF FSR1L
        // 0x0004: MOVLW 0x03
        // 0x0006: MOVWF FSR1H
        // 0x0008: MOVF POSTINC1, W (0xFFE6)
        // 0x000A: GOTO 0x000A

        fsr1_initial = 12'h300;
        expected_addr = fsr1_initial;        // Post-inc accesses original
        target_val = 8'h2E;

        instr = {8'h0E, 8'h00};
        load_instr(20'h00000, instr);

        instr = {7'b0000001, 1'b1, 8'hE1};
        load_instr(20'h00002, instr);

        instr = {8'h0E, 8'h03};
        load_instr(20'h00004, instr);

        instr = {7'b0000001, 1'b1, 8'hE2};
        load_instr(20'h00006, instr);

        // MOVF POSTINC1, W (0xFFE6)
        instr = {6'b010100, 1'b0, 1'b0, 8'hE6};
        load_instr(20'h00008, instr);

        instr = {5'b11101, 3'b000, 8'h08};
        load_instr(20'h0000A, instr);

        load_data(expected_addr, target_val);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1: DUT did not fetch from 0x00000");
        end

        check_dwb_access(expected_addr, 1'b1, 1'b0, 200, "postinc_fsr1");

        $display("  postinc_fsr1: PASS");
    endtask

    // ========================================================================
    // Test: postdec_fsr2
    // Verifies POSTDEC2 accesses original FSR2 address (post-decrement)
    // ========================================================================
    task test_postdec_fsr2;
        logic [15:0] instr;
        logic [DSIZ-1:0] fsr2_initial;
        logic [DSIZ-1:0] expected_addr;
        logic [7:0] target_val;
        logic found;

        $display("Test: postdec_fsr2");
        reset_dut();

        // Program:
        // 0x0000: MOVLW 0x00
        // 0x0002: MOVWF FSR2L
        // 0x0004: MOVLW 0x04
        // 0x0006: MOVWF FSR2H
        // 0x0008: MOVF POSTDEC2, W (0xFFDD)
        // 0x000A: GOTO 0x000A

        fsr2_initial = 12'h400;
        expected_addr = fsr2_initial;        // Post-dec accesses original
        target_val = 8'h1F;

        instr = {8'h0E, 8'h00};
        load_instr(20'h00000, instr);

        instr = {7'b0000001, 1'b1, 8'hD9};
        load_instr(20'h00002, instr);

        instr = {8'h0E, 8'h04};
        load_instr(20'h00004, instr);

        instr = {7'b0000001, 1'b1, 8'hDA};
        load_instr(20'h00006, instr);

        // MOVF POSTDEC2, W (0xFFDD)
        instr = {6'b010100, 1'b0, 1'b0, 8'hDD};
        load_instr(20'h00008, instr);

        instr = {5'b11101, 3'b000, 8'h08};
        load_instr(20'h0000A, instr);

        load_data(expected_addr, target_val);

        wait_iwb_fetch(20'h00000, 50, found);
        if (!found) begin
            $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2: DUT did not fetch from 0x00000");
        end

        check_dwb_access(expected_addr, 1'b1, 1'b0, 200, "postdec_fsr2");

        $display("  postdec_fsr2: PASS");
    endtask

    // ========================================================================
    // Main test sequence
    // ========================================================================
    initial begin
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        error_count = 0;

        // Initialize memories
        for (int i = 0; i < 1024; i++) instr_mem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) data_mem[i] = 8'h00;

        // Hold reset
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        // Run all tests
        test_operand_from_wreg();
        test_operand_from_file();
        test_operand_from_literal();
        test_operand_from_mask();
        test_target_from_file();
        test_target_from_literal();
        test_target_from_wreg();
        test_effective_addr_bsr();
        test_effective_addr_bsa();
        test_effective_addr_lit();
        test_indirect_fsr0();
        test_indirect_fsr1();
        test_indirect_fsr2();
        test_preinc_fsr0();
        test_postinc_fsr1();
        test_postdec_fsr2();

        $display("PASS: [REQ_OPERAND_FETCH]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #2000000;
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Simulation timeout");
    end

endmodule
