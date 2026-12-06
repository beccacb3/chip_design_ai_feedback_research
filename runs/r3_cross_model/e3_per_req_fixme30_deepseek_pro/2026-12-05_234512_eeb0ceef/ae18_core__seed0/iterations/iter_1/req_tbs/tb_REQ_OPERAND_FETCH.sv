// Testbench for REQ_OPERAND_FETCH
// Verifies operand fetching from various sources and target routing
// for the ae18_core module.
// Icarus Verilog compatible with -g2012 option.

`timescale 1ns / 1ps

module tb_REQ_OPERAND_FETCH;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic                clk_i;
    logic                rst_i;
    logic [15:0]         iwb_dat_i;
    logic                iwb_ack_i;
    logic [7:0]          dwb_dat_i;
    logic                dwb_ack_i;
    logic [1:0]          int_i;
    logic [7:6]          inte_i;

    logic                wb_clk_o;
    logic                wb_rst_o;
    logic [ISIZ-1:0]     iwb_adr_o;
    logic [15:0]         iwb_dat_o;
    logic                iwb_stb_o;
    logic                iwb_we_o;
    logic [1:0]          iwb_sel_o;
    logic [DSIZ-1:0]     dwb_adr_o;
    logic [7:0]          dwb_dat_o;
    logic                dwb_stb_o;
    logic                dwb_we_o;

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

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] imem [0:1023];

    // Data memory model
    logic [7:0] dmem [0:4095];

    // Test control
    integer cycle_count;
    integer error_count;
    integer test_num;

    // ====================================================================
    // Helper tasks - no empty parentheses for Icarus compatibility
    // ====================================================================

    // Task to load instruction into IMEM
    task automatic load_instruction;
        input [ISIZ-1:0] addr;
        input [15:0] instr;
        begin
            imem[addr[ISIZ-1:1]] = instr;
        end
    endtask

    // Task to load data into DMEM
    task automatic load_dmem;
        input [DSIZ-1:0] addr;
        input [7:0] data;
        begin
            dmem[addr] = data;
        end
    endtask

    // Task to apply reset
    task automatic apply_reset;
        begin
            rst_i <= 1'b1;
            iwb_ack_i <= 1'b0;
            dwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
            dwb_dat_i <= 8'h00;
            int_i <= 2'b00;
            inte_i <= 2'b00;
            repeat(5) @(posedge clk_i);
            rst_i <= 1'b0;
            repeat(2) @(posedge clk_i);
        end
    endtask

    // Task to respond to IWB requests
    task automatic handle_iwb;
        begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= imem[iwb_adr_o[ISIZ-1:1]];
            end else if (!iwb_stb_o) begin
                iwb_ack_i <= 1'b0;
            end
        end
    endtask

    // Task to respond to DWB requests
    task automatic handle_dwb;
        begin
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_ack_i <= 1'b1;
                if (!dwb_we_o) begin
                    dwb_dat_i <= dmem[dwb_adr_o];
                end else begin
                    dmem[dwb_adr_o] <= dwb_dat_o;
                end
            end else if (!dwb_stb_o) begin
                dwb_ack_i <= 1'b0;
            end
        end
    endtask

    // Task to run cycles and handle bus responses
    task automatic run_cycles;
        input int n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(negedge clk_i);
                handle_iwb();
                handle_dwb();
                @(posedge clk_i);
                #1; // Small delay to avoid races
                cycle_count = cycle_count + 1;
            end
        end
    endtask

    // Task to check DWB access
    task automatic check_dwb_access;
        input [DSIZ-1:0] expected_addr;
        input logic      expected_stb;
        input [1023:0]   context_str;  // Fixed-width string buffer
        begin
            if (expected_stb) begin
                if (dwb_adr_o !== expected_addr) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: DWB address mismatch. Expected 0x%0h, got 0x%0h",
                           context_str, expected_addr, dwb_adr_o);
                end
                if (dwb_stb_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: DWB strobe not asserted", context_str);
                end
                if (dwb_we_o !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: DWB write enable asserted during read", context_str);
                end
            end else begin
                if (dwb_stb_o !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: DWB strobe asserted when not expected", context_str);
                end
            end
        end
    endtask

    // Task to wait for DWB access and check it
    task automatic wait_and_check_dwb;
        input [DSIZ-1:0] expected_addr;
        input [1023:0]   context_str;
        integer timeout;
        begin
            timeout = 100;
            while (!dwb_stb_o && timeout > 0) begin
                run_cycles(1);
                timeout = timeout - 1;
            end
            if (timeout == 0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: Timeout waiting for DWB strobe", context_str);
            end
            check_dwb_access(expected_addr, 1'b1, context_str);
        end
    endtask

    // Task to wait for DWB write and check it
    task automatic wait_and_check_dwb_write;
        input [DSIZ-1:0] expected_addr;
        input [1023:0]   context_str;
        integer timeout;
        begin
            timeout = 100;
            while (!(dwb_stb_o && dwb_we_o) && timeout > 0) begin
                run_cycles(1);
                timeout = timeout - 1;
            end
            if (timeout == 0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: Timeout waiting for DWB write strobe", context_str);
            end
            if (dwb_adr_o !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: DWB write address mismatch. Expected 0x%0h, got 0x%0h",
                       context_str, expected_addr, dwb_adr_o);
            end
        end
    endtask

    // ====================================================================
    // Test: operand_from_wreg
    // Verify that the core can use WREG as a source operand
    // Strategy: Use MOVLW to load WREG, then ADDWF to add WREG to a file
    // register. The ADDWF instruction uses WREG as source operand.
    // ====================================================================
    task automatic test_operand_from_wreg;
        reg [1023:0] ctx;
        begin
            ctx = "operand_from_wreg";
            $display("Running test: %s", ctx);

            apply_reset();

            // MOVLW 0x55 - move literal to WREG (opcode 0x0E + literal)
            load_instruction(20'h00000, 16'h0E55);
            // MOVWF 0x000 - move WREG to file register (opcode 0x6E + addr)
            load_instruction(20'h00002, 16'h6E00);
            // ADDWF 0x001, F - add WREG to file register 0x001, store in file
            // This uses WREG as source operand (opcode 0x26 + addr)
            load_instruction(20'h00004, 16'h2601);

            // Initialize data memory
            load_dmem(12'h000, 8'h00);
            load_dmem(12'h001, 8'h0A);

            // Run through MOVLW and MOVWF
            run_cycles(20);

            // Verify WREG was written to address 0x000
            if (dmem[12'h000] !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: WREG value not written correctly. Expected 0x55, got 0x%0h",
                       ctx, dmem[12'h000]);
            end

            // Now check ADDWF result - it should read from address 0x001
            // and use WREG as the other operand
            // Result: 0x55 + 0x0A = 0x5F
            run_cycles(20);

            if (dmem[12'h001] !== 8'h5F) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: ADDWF result incorrect. Expected 0x5F, got 0x%0h",
                       ctx, dmem[12'h001]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: operand_from_file
    // Verify that the core can fetch operands from file registers via DWB
    // Strategy: Use MOVF to read a file register. This triggers a DWB read.
    // ====================================================================
    task automatic test_operand_from_file;
        reg [1023:0] ctx;
        begin
            ctx = "operand_from_file";
            $display("Running test: %s", ctx);

            apply_reset();

            // MOVF 0x010, W - move file register 0x010 to WREG
            // This fetches operand from file register (opcode 0x50 + addr)
            load_instruction(20'h00000, 16'h5010);

            // Initialize data memory
            load_dmem(12'h010, 8'h3C);

            // Run and check DWB access
            run_cycles(5);

            // Wait for DWB access to address 0x010
            wait_and_check_dwb(12'h010, ctx);

            // Complete the read
            run_cycles(20);

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: operand_from_literal
    // Verify that the core can use literal values as operands
    // Strategy: MOVLW loads a literal, ADDLW adds a literal to WREG.
    // ====================================================================
    task automatic test_operand_from_literal;
        reg [1023:0] ctx;
        begin
            ctx = "operand_from_literal";
            $display("Running test: %s", ctx);

            apply_reset();

            // MOVLW 0x7B - move literal 0x7B to WREG
            load_instruction(20'h00000, 16'h0E7B);
            // ADDLW 0x05 - add literal 0x05 to WREG
            load_instruction(20'h00002, 16'h0F05);

            run_cycles(10);

            // After ADDLW, WREG should be 0x7B + 0x05 = 0x80
            // Verify by storing WREG to memory
            // MOVWF 0x020
            load_instruction(20'h00004, 16'h6E20);
            load_dmem(12'h020, 8'h00);

            run_cycles(20);

            if (dmem[12'h020] !== 8'h80) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: Literal add result incorrect. Expected 0x80, got 0x%0h",
                       ctx, dmem[12'h020]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: operand_from_mask
    // Verify that the core can use bit masks as operands
    // Strategy: BSF/BCF use bit masks derived from the bit number field.
    // ====================================================================
    task automatic test_operand_from_mask;
        reg [1023:0] ctx;
        begin
            ctx = "operand_from_mask";
            $display("Running test: %s", ctx);

            apply_reset();

            // BSF 0x030, 3 - set bit 3 in file register 0x030
            // This uses a bit mask (1 << 3 = 0x08)
            load_instruction(20'h00000, 16'h8C30);
            load_dmem(12'h030, 8'h00);

            run_cycles(10);

            // Wait for the operation to complete
            run_cycles(20);

            if (dmem[12'h030] !== 8'h08) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: Bit set result incorrect. Expected 0x08, got 0x%0h",
                       ctx, dmem[12'h030]);
            end

            // BCF 0x030, 3 - clear bit 3
            load_instruction(20'h00002, 16'h9C30);
            run_cycles(20);

            if (dmem[12'h030] !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: Bit clear result incorrect. Expected 0x00, got 0x%0h",
                       ctx, dmem[12'h030]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: target_from_file
    // Verify that the core can target file registers for results
    // Strategy: MOVWF writes WREG to a file register.
    // ====================================================================
    task automatic test_target_from_file;
        reg [1023:0] ctx;
        begin
            ctx = "target_from_file";
            $display("Running test: %s", ctx);

            apply_reset();

            // MOVLW 0x42
            load_instruction(20'h00000, 16'h0E42);
            // MOVWF 0x040 - target file register 0x040
            load_instruction(20'h00002, 16'h6E40);
            load_dmem(12'h040, 8'h00);

            run_cycles(10);
            run_cycles(20);

            if (dmem[12'h040] !== 8'h42) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: File target write incorrect. Expected 0x42, got 0x%0h",
                       ctx, dmem[12'h040]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: target_from_literal
    // Verify that the core can target literal addresses
    // Strategy: MOVWF with a literal address field.
    // ====================================================================
    task automatic test_target_from_literal;
        reg [1023:0] ctx;
        begin
            ctx = "target_from_literal";
            $display("Running test: %s", ctx);

            apply_reset();

            // MOVLW 0x77
            load_instruction(20'h00000, 16'h0E77);
            // MOVWF 0x050 - literal address 0x050
            load_instruction(20'h00002, 16'h6E50);
            load_dmem(12'h050, 8'h00);

            run_cycles(10);
            run_cycles(20);

            if (dmem[12'h050] !== 8'h77) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: Literal target write incorrect. Expected 0x77, got 0x%0h",
                       ctx, dmem[12'h050]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: target_from_wreg
    // Verify that the core can target WREG for results
    // Strategy: MOVF with destination WREG (d=0).
    // ====================================================================
    task automatic test_target_from_wreg;
        reg [1023:0] ctx;
        begin
            ctx = "target_from_wreg";
            $display("Running test: %s", ctx);

            apply_reset();

            // MOVLW 0x33
            load_instruction(20'h00000, 16'h0E33);
            // MOVWF 0x060 - store to file first
            load_instruction(20'h00002, 16'h6E60);
            load_dmem(12'h060, 8'h00);
            // MOVF 0x060, W - read file to WREG (target is WREG)
            load_instruction(20'h00004, 16'h5060);

            run_cycles(10);
            run_cycles(20);

            // Now store WREG to another location to verify
            // MOVWF 0x061
            load_instruction(20'h00006, 16'h6E61);
            load_dmem(12'h061, 8'h00);
            run_cycles(20);

            if (dmem[12'h061] !== 8'h33) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: WREG target incorrect. Expected 0x33, got 0x%0h",
                       ctx, dmem[12'h061]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: effective_addr_bsr
    // Verify effective address computation using Bank Select Register
    // Strategy: Set BSR via MOVLB, then access a file register. The
    // effective address should be (BSR << 8) | file_addr.
    // ====================================================================
    task automatic test_effective_addr_bsr;
        reg [1023:0] ctx;
        begin
            ctx = "effective_addr_bsr";
            $display("Running test: %s", ctx);

            apply_reset();

            // Set BSR to 0x02 (bank 2)
            // MOVLB 0x02
            load_instruction(20'h00000, 16'h0102);
            // MOVLW 0x55
            load_instruction(20'h00002, 16'h0E55);
            // MOVWF 0x070 - this should access address (BSR << 8) | 0x070 = 0x270
            load_instruction(20'h00004, 16'h6E70);

            // Initialize expected memory location
            load_dmem(12'h270, 8'h00);

            run_cycles(10);
            run_cycles(30);

            if (dmem[12'h270] !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: BSR-based addressing incorrect. Expected 0x55 at 0x270, got 0x%0h",
                       ctx, dmem[12'h270]);
            end

            // Also verify that address 0x070 was NOT written
            if (dmem[12'h070] !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: Address 0x070 was incorrectly written", ctx);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: effective_addr_bsa
    // Verify effective address computation using BSR with access bank
    // Strategy: Set BSR, then access an address >= 0x080. BSR should apply.
    // ====================================================================
    task automatic test_effective_addr_bsa;
        reg [1023:0] ctx;
        begin
            ctx = "effective_addr_bsa";
            $display("Running test: %s", ctx);

            apply_reset();

            // Set BSR to 0x03
            // MOVLB 0x03
            load_instruction(20'h00000, 16'h0103);
            // MOVLW 0x66
            load_instruction(20'h00002, 16'h0E66);
            // MOVWF 0x080 - access bank address (0x080 >= 0x080, so BSR applies)
            // Address = (BSR << 8) | 0x080 = 0x380
            load_instruction(20'h00004, 16'h6E80);

            load_dmem(12'h380, 8'h00);

            run_cycles(10);
            run_cycles(30);

            if (dmem[12'h380] !== 8'h66) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: BSA-based addressing incorrect. Expected 0x66 at 0x380, got 0x%0h",
                       ctx, dmem[12'h380]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: effective_addr_lit
    // Verify effective address computation using literal address
    // Strategy: MOVWF with a literal address directly from instruction.
    // ====================================================================
    task automatic test_effective_addr_lit;
        reg [1023:0] ctx;
        begin
            ctx = "effective_addr_lit";
            $display("Running test: %s", ctx);

            apply_reset();

            // MOVLW 0x11
            load_instruction(20'h00000, 16'h0E11);
            // MOVWF 0x090 - literal address 0x090
            load_instruction(20'h00002, 16'h6E90);
            load_dmem(12'h090, 8'h00);

            run_cycles(10);
            run_cycles(20);

            if (dmem[12'h090] !== 8'h11) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: Literal address incorrect. Expected 0x11 at 0x090, got 0x%0h",
                       ctx, dmem[12'h090]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: indirect_fsr0
    // Verify indirect addressing using FSR0 (INDF0)
    // Strategy: Set FSR0H:FSR0L to point to a memory address, then
    // write to INDF0. The write should go to the address in FSR0.
    // ====================================================================
    task automatic test_indirect_fsr0;
        reg [1023:0] ctx;
        begin
            ctx = "indirect_fsr0";
            $display("Running test: %s", ctx);

            apply_reset();

            // Set up FSR0 to point to address 0x200
            // Write to FSR0L (0xFE9) and FSR0H (0xFEA)
            // MOVLW 0x00 - low byte of 0x200
            load_instruction(20'h00000, 16'h0E00);
            // MOVWF 0xFE9 - FSR0L
            load_instruction(20'h00002, 16'h6EE9);
            // MOVLW 0x02 - high byte of 0x200
            load_instruction(20'h00004, 16'h0E02);
            // MOVWF 0xFEA - FSR0H
            load_instruction(20'h00006, 16'h6EEA);

            // Now use INDF0 to write data
            // MOVLW 0xAB
            load_instruction(20'h00008, 16'h0EAB);
            // MOVWF 0xFEF - INDF0 (address 0xFEF)
            load_instruction(20'h0000A, 16'h6EEF);

            load_dmem(12'h200, 8'h00);

            run_cycles(10);
            run_cycles(40);

            if (dmem[12'h200] !== 8'hAB) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: INDF0 indirect write incorrect. Expected 0xAB at 0x200, got 0x%0h",
                       ctx, dmem[12'h200]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: indirect_fsr1
    // Verify indirect addressing using FSR1 (INDF1)
    // ====================================================================
    task automatic test_indirect_fsr1;
        reg [1023:0] ctx;
        begin
            ctx = "indirect_fsr1";
            $display("Running test: %s", ctx);

            apply_reset();

            // Set up FSR1 to point to address 0x300
            // MOVLW 0x00
            load_instruction(20'h00000, 16'h0E00);
            // MOVWF 0xFE1 - FSR1L
            load_instruction(20'h00002, 16'h6EE1);
            // MOVLW 0x03
            load_instruction(20'h00004, 16'h0E03);
            // MOVWF 0xFE2 - FSR1H
            load_instruction(20'h00006, 16'h6EE2);

            // Use INDF1 to write data
            // MOVLW 0xCD
            load_instruction(20'h00008, 16'h0ECD);
            // MOVWF 0xFE7 - INDF1
            load_instruction(20'h0000A, 16'h6EE7);

            load_dmem(12'h300, 8'h00);

            run_cycles(10);
            run_cycles(40);

            if (dmem[12'h300] !== 8'hCD) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: INDF1 indirect write incorrect. Expected 0xCD at 0x300, got 0x%0h",
                       ctx, dmem[12'h300]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: indirect_fsr2
    // Verify indirect addressing using FSR2 (INDF2)
    // ====================================================================
    task automatic test_indirect_fsr2;
        reg [1023:0] ctx;
        begin
            ctx = "indirect_fsr2";
            $display("Running test: %s", ctx);

            apply_reset();

            // Set up FSR2 to point to address 0x400
            // MOVLW 0x00
            load_instruction(20'h00000, 16'h0E00);
            // MOVWF 0xFD9 - FSR2L
            load_instruction(20'h00002, 16'h6ED9);
            // MOVLW 0x04
            load_instruction(20'h00004, 16'h0E04);
            // MOVWF 0xFDA - FSR2H
            load_instruction(20'h00006, 16'h6EDA);

            // Use INDF2 to write data
            // MOVLW 0xEF
            load_instruction(20'h00008, 16'h0EEF);
            // MOVWF 0xFDF - INDF2
            load_instruction(20'h0000A, 16'h6EDF);

            load_dmem(12'h400, 8'h00);

            run_cycles(10);
            run_cycles(40);

            if (dmem[12'h400] !== 8'hEF) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: INDF2 indirect write incorrect. Expected 0xEF at 0x400, got 0x%0h",
                       ctx, dmem[12'h400]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: preinc_fsr0
    // Verify pre-increment addressing using FSR0 (PREINC0)
    // Strategy: Write to PREINC0. The core should increment FSR0 first,
    // then write to the new address.
    // ====================================================================
    task automatic test_preinc_fsr0;
        reg [1023:0] ctx;
        begin
            ctx = "preinc_fsr0";
            $display("Running test: %s", ctx);

            apply_reset();

            // Set up FSR0 to point to address 0x500
            // MOVLW 0x00
            load_instruction(20'h00000, 16'h0E00);
            // MOVWF 0xFE9 - FSR0L
            load_instruction(20'h00002, 16'h6EE9);
            // MOVLW 0x05
            load_instruction(20'h00004, 16'h0E05);
            // MOVWF 0xFEA - FSR0H
            load_instruction(20'h00006, 16'h6EEA);

            // Use PREINC0 to write data (should increment FSR0 first, then write)
            // MOVLW 0x12
            load_instruction(20'h00008, 16'h0E12);
            // MOVWF 0xFEC - PREINC0
            load_instruction(20'h0000A, 16'h6EEC);

            load_dmem(12'h501, 8'h00); // Pre-increment: 0x500 + 1 = 0x501

            run_cycles(10);
            run_cycles(40);

            if (dmem[12'h501] !== 8'h12) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: PREINC0 write incorrect. Expected 0x12 at 0x501, got 0x%0h",
                       ctx, dmem[12'h501]);
            end

            // Verify FSR0 was incremented
            // Read FSR0L back by using MOVF
            // MOVF 0xFE9, W
            load_instruction(20'h0000C, 16'h50E9);
            // MOVWF 0x600
            load_instruction(20'h0000E, 16'h6E00);
            load_dmem(12'h600, 8'h00);
            run_cycles(30);

            if (dmem[12'h600] !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: FSR0L not incremented. Expected 0x01, got 0x%0h",
                       ctx, dmem[12'h600]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: postinc_fsr1
    // Verify post-increment addressing using FSR1 (POSTINC1)
    // Strategy: Write to POSTINC1. The core should write to the current
    // address, then increment FSR1.
    // ====================================================================
    task automatic test_postinc_fsr1;
        reg [1023:0] ctx;
        begin
            ctx = "postinc_fsr1";
            $display("Running test: %s", ctx);

            apply_reset();

            // Set up FSR1 to point to address 0x700
            // MOVLW 0x00
            load_instruction(20'h00000, 16'h0E00);
            // MOVWF 0xFE1 - FSR1L
            load_instruction(20'h00002, 16'h6EE1);
            // MOVLW 0x07
            load_instruction(20'h00004, 16'h0E07);
            // MOVWF 0xFE2 - FSR1H
            load_instruction(20'h00006, 16'h6EE2);

            // Use POSTINC1 to write data (should write to current address, then increment)
            // MOVLW 0x34
            load_instruction(20'h00008, 16'h0E34);
            // MOVWF 0xFE6 - POSTINC1
            load_instruction(20'h0000A, 16'h6EE6);

            load_dmem(12'h700, 8'h00);

            run_cycles(10);
            run_cycles(40);

            if (dmem[12'h700] !== 8'h34) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: POSTINC1 write incorrect. Expected 0x34 at 0x700, got 0x%0h",
                       ctx, dmem[12'h700]);
            end

            // Verify FSR1 was incremented
            // MOVF 0xFE1, W
            load_instruction(20'h0000C, 16'h50E1);
            // MOVWF 0x701
            load_instruction(20'h0000E, 16'h6E01);
            load_dmem(12'h701, 8'h00);
            run_cycles(30);

            if (dmem[12'h701] !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: FSR1L not incremented. Expected 0x01, got 0x%0h",
                       ctx, dmem[12'h701]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Test: postdec_fsr2
    // Verify post-decrement addressing using FSR2 (POSTDEC2)
    // Strategy: Write to POSTDEC2. The core should write to the current
    // address, then decrement FSR2.
    // ====================================================================
    task automatic test_postdec_fsr2;
        reg [1023:0] ctx;
        begin
            ctx = "postdec_fsr2";
            $display("Running test: %s", ctx);

            apply_reset();

            // Set up FSR2 to point to address 0x800
            // MOVLW 0x00
            load_instruction(20'h00000, 16'h0E00);
            // MOVWF 0xFD9 - FSR2L
            load_instruction(20'h00002, 16'h6ED9);
            // MOVLW 0x08
            load_instruction(20'h00004, 16'h0E08);
            // MOVWF 0xFDA - FSR2H
            load_instruction(20'h00006, 16'h6EDA);

            // Use POSTDEC2 to write data (should write to current address, then decrement)
            // MOVLW 0x56
            load_instruction(20'h00008, 16'h0E56);
            // MOVWF 0xFDD - POSTDEC2
            load_instruction(20'h0000A, 16'h6EDD);

            load_dmem(12'h800, 8'h00);

            run_cycles(10);
            run_cycles(40);

            if (dmem[12'h800] !== 8'h56) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: POSTDEC2 write incorrect. Expected 0x56 at 0x800, got 0x%0h",
                       ctx, dmem[12'h800]);
            end

            // Verify FSR2 was decremented
            // MOVF 0xFD9, W
            load_instruction(20'h0000C, 16'h50D9);
            // MOVWF 0x801
            load_instruction(20'h0000E, 16'h6E01);
            load_dmem(12'h801, 8'h00);
            run_cycles(30);

            if (dmem[12'h801] !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_OPERAND_FETCH] %0s: FSR2L not decremented. Expected 0xFF, got 0x%0h",
                       ctx, dmem[12'h801]);
            end

            $display("PASS: %s", ctx);
        end
    endtask

    // ====================================================================
    // Main test sequence
    // ====================================================================
    initial begin
        integer i;

        // Initialize
        clk_i = 1'b0;
        rst_i = 1'b1;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        int_i = 2'b00;
        inte_i = 2'b00;
        cycle_count = 0;
        error_count = 0;
        test_num = 0;

        // Initialize memories
        for (i = 0; i < 1024; i = i + 1) imem[i] = 16'h0000;
        for (i = 0; i < 4096; i = i + 1) dmem[i] = 8'h00;

        // Release reset
        repeat(10) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);

        $display("==============================================");
        $display("Starting REQ_OPERAND_FETCH tests");
        $display("==============================================");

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

        $display("==============================================");
        $display("PASS: [REQ_OPERAND_FETCH]");
        $display("ALL TESTS PASSED");
        $display("==============================================");
        $finish;
    end

    // Watchdog for simulation timeout
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Simulation timeout");
    end

endmodule
