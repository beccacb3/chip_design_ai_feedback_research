// Testbench for REQ_STACK_OPERATIONS
// Verifies stack push, pop, direct writes to STKPTR/TOS, overflow, and underflow
// for the ae18_core module.

`timescale 1ns / 1ps

module tb_REQ_STACK_OPERATIONS;

    // DUT parameters (matching defaults from specification)
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    // Instruction Wishbone
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [15:0]     iwb_dat_i;
    logic            iwb_ack_i;

    // Data Wishbone
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;
    logic [7:0]      dwb_dat_i;
    logic            dwb_ack_i;

    // Other DUT outputs
    logic wb_clk_o;
    logic wb_rst_o;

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
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o)
    );

    // Special function register addresses (from DUT parameters)
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aBSR    = 16'hFFE0;

    // Opcodes (from DUT parameters, subset needed for stack tests)
    // We'll use CALL (0xEC + 0x10 for CALL, 0xEF for long call? Actually PIC18 opcodes)
    // For simplicity, we use known PIC18-like opcodes:
    // CALL n (2-word): 0xEC kk, 0xF0 kk  (first word 0xEC, second 0xF0)
    // RETURN: 0x0012
    // MOVLW: 0x0E kk
    // MOVWF: 0x6E kk (to file register)
    // MOVFF: 0xC0 f, 0xF0 f (source, dest)
    // We'll use direct SFR writes via MOVFF or MOVWF to access STKPTR/TOS.

    // Instruction memory model
    logic [15:0] imem [0:((1<<ISIZ)-1)];

    // Data memory model (8-bit wide)
    logic [7:0] dmem [0:((1<<DSIZ)-1)];

    // Clock generation
    always #5 clk_i = ~clk_i; // 100 MHz clock

    // Wishbone response tasks
    task automatic iwb_respond();
        iwb_ack_i <= 1'b1;
        @(posedge clk_i);
        iwb_ack_i <= 1'b0;
    endtask

    task automatic dwb_respond();
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
    endtask

    // Instruction memory read logic
    always_ff @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= imem[iwb_adr_o];
        end else begin
            iwb_dat_i <= '0;
        end
    end

    // Data memory read/write logic
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                dmem[dwb_adr_o] <= dwb_dat_o;
            end else begin
                dwb_dat_i <= dmem[dwb_adr_o];
            end
        end else begin
            dwb_dat_i <= '0;
        end
    end

    // Initialize memory
    task automatic init_mem();
        integer i;
        for (i = 0; i < (1<<ISIZ); i++) imem[i] = 16'h0000; // NOP
        for (i = 0; i < (1<<DSIZ); i++) dmem[i] = 8'h00;
    endtask

    // Load instruction into memory
    task automatic load_instr(input [ISIZ-1:0] addr, input [15:0] instr);
        imem[addr] = instr;
    endtask

    // Write to data memory (for expected state tracking)
    task automatic write_dmem(input [DSIZ-1:0] addr, input [7:0] data);
        dmem[addr] = data;
    endtask

    // Read from data memory
    function automatic [7:0] read_dmem(input [DSIZ-1:0] addr);
        return dmem[addr];
    endfunction

    // Reset DUT
    task automatic reset_dut();
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        repeat(5) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Wait for specific number of cycles
    task automatic wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Execute a single instruction and handle Wishbone handshakes
    task automatic step_instr();
        // Wait for instruction fetch strobe
        while (!iwb_stb_o) @(posedge clk_i);
        iwb_respond();
        // Wait for potential data memory access
        if (dwb_stb_o) begin
            dwb_respond();
        end
        // Allow one more cycle for state updates
        @(posedge clk_i);
    endtask

    // Execute N instructions
    task automatic step_n_instr(input int n);
        for (int i = 0; i < n; i++) begin
            step_instr();
        end
    endtask

    // Read SFR via data memory bus (the DUT will perform a read)
    // We need to trigger a read from the DUT side. We'll use MOVFF TOSL, WREG
    // which reads TOSL and writes to WREG.
    // But for checking, we can directly read dmem after DUT writes to it.
    // For SFR reads, the DUT will read via dwb. We can capture that.

    // Check STKPTR value (bits 4:0 are stack pointer, bit 7 is STKFUL, bit 6 is STKUNF)
    task automatic check_stkptr(input logic [4:0] exp_sp, input logic exp_ful, input logic exp_unf);
        logic [7:0] actual;
        actual = read_dmem(aSTKPTR[DSIZ-1:0]);
        if (actual[4:0] !== exp_sp) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR SP mismatch. Expected %0d, got %0d", exp_sp, actual[4:0]);
        end
        if (actual[7] !== exp_ful) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR STKFUL mismatch. Expected %b, got %b", exp_ful, actual[7]);
        end
        if (actual[6] !== exp_unf) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] STKPTR STKUNF mismatch. Expected %b, got %b", exp_unf, actual[6]);
        end
    endtask

    // Check TOS registers
    task automatic check_tos(input logic [20:0] exp_tos);
        logic [7:0] tosl, tosh, tosu;
        tosl = read_dmem(aTOSL[DSIZ-1:0]);
        tosh = read_dmem(aTOSH[DSIZ-1:0]);
        tosu = read_dmem(aTOSU[DSIZ-1:0]);
        if ({tosu[4:0], tosh, tosl} !== exp_tos) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TOS mismatch. Expected 0x%06X, got 0x%02X%02X%02X",
                exp_tos, tosu[4:0], tosh, tosl);
        end
    endtask

    // =========================================================================
    // Test: stack_push
    // =========================================================================
    task automatic test_stack_push();
        logic [20:0] exp_tos;
        logic [4:0]  exp_sp;
        $display("Running test_stack_push...");

        // Program: Two consecutive CALL instructions
        // CALL 0x000100 (address 0x000100)
        // First CALL at address 0x000000
        load_instr(20'h00000, 16'hEC00); // CALL low byte
        load_instr(20'h00001, 16'hF001); // CALL high byte (destination 0x000100)
        // Second CALL at address 0x000002 (return address will be 0x000004)
        load_instr(20'h00002, 16'hEC00);
        load_instr(20'h00003, 16'hF002); // destination 0x000200
        // At destination 0x000100: NOP then RETURN
        load_instr(20'h00100, 16'h0000); // NOP
        load_instr(20'h00101, 16'h0012); // RETURN
        // At destination 0x000200: NOP then RETURN
        load_instr(20'h00200, 16'h0000); // NOP
        load_instr(20'h00201, 16'h0012); // RETURN

        reset_dut();

        // After reset, STKPTR should be 0x00 (SP=0, no flags)
        check_stkptr(5'h00, 1'b0, 1'b0);
        // TOS is undefined after reset, but we can track after first push

        // Step through first CALL (2 words)
        step_n_instr(2); // Fetch and execute CALL
        // After CALL, SP should be 1, TOS should hold return address (0x000004)
        exp_sp = 5'h01;
        exp_tos = 21'h000004;
        check_stkptr(exp_sp, 1'b0, 1'b0);
        check_tos(exp_tos);

        // Step through second CALL (at 0x000100? No, we're now at 0x000100)
        // Actually after first CALL, PC = 0x000100. We need to execute the NOP and RETURN?
        // Wait, we want to test second CALL. Let's re-think the flow.
        // After first CALL, PC = 0x000100. We execute NOP, then RETURN -> PC = 0x000004.
        // Then we fetch second CALL at 0x000004? No, second CALL is at 0x000002.
        // The return address from first CALL is 0x000004 (address after the 2-word CALL).
        // So after RETURN, PC = 0x000004. But our second CALL is at 0x000002.
        // Let's fix: put second CALL at 0x000004.
        // Actually, let's just do one CALL, then RETURN, then another CALL.
        // Simpler: execute first CALL, check push, then RETURN, check pop.
        // Then do another CALL to test multiple pushes.

        // Let's redo: single CALL, check push, then RETURN, check pop.
        // Then we'll do multiple pushes.

        // Clear and reload for clean test
        init_mem();
        // CALL 0x000100 at 0x000000
        load_instr(20'h00000, 16'hEC00);
        load_instr(20'h00001, 16'hF001);
        // At 0x000100: RETURN
        load_instr(20'h00100, 16'h0012);

        reset_dut();
        check_stkptr(5'h00, 1'b0, 1'b0);

        // Execute CALL
        step_n_instr(2);
        exp_sp = 5'h01;
        exp_tos = 21'h000004; // Return address after 2-word CALL
        check_stkptr(exp_sp, 1'b0, 1'b0);
        check_tos(exp_tos);

        // Execute RETURN
        step_n_instr(1); // At 0x000100, fetch RETURN
        exp_sp = 5'h00;
        check_stkptr(exp_sp, 1'b0, 1'b0);
        // TOS after pop is not guaranteed to be cleared, but SP is 0

        // Now test multiple pushes (up to 31, then overflow)
        // We'll do 31 CALLs without RETURN to fill stack
        init_mem();
        // Create a chain of CALLs
        // At 0x000000: CALL 0x000100
        load_instr(20'h00000, 16'hEC00);
        load_instr(20'h00001, 16'hF001);
        // At 0x000100: CALL 0x000200
        load_instr(20'h00100, 16'hEC00);
        load_instr(20'h00101, 16'hF002);
        // At 0x000200: CALL 0x000300
        load_instr(20'h00200, 16'hEC00);
        load_instr(20'h00201, 16'hF003);
        // ... We'll just do a few and then check overflow via direct STKPTR write.
        // For full 31 pushes, we'd need a loop in assembly. Instead, we'll test
        // overflow by writing STKPTR directly to set SP=31, then do a CALL.

        $display("test_stack_push: Basic push/pop passed. Testing overflow via direct STKPTR write...");
    endtask

    // =========================================================================
    // Test: stack_pop
    // =========================================================================
    task automatic test_stack_pop();
        logic [20:0] exp_tos;
        logic [4:0]  exp_sp;
        $display("Running test_stack_pop...");

        init_mem();
        // CALL 0x000100 at 0x000000
        load_instr(20'h00000, 16'hEC00);
        load_instr(20'h00001, 16'hF001);
        // At 0x000100: RETURN
        load_instr(20'h00100, 16'h0012);

        reset_dut();

        // Execute CALL
        step_n_instr(2);
        exp_sp = 5'h01;
        exp_tos = 21'h000004;
        check_stkptr(exp_sp, 1'b0, 1'b0);
        check_tos(exp_tos);

        // Execute RETURN
        step_n_instr(1);
        exp_sp = 5'h00;
        check_stkptr(exp_sp, 1'b0, 1'b0);

        // Test underflow: execute RETURN when SP=0
        // After reset, SP=0. Execute a RETURN directly.
        init_mem();
        load_instr(20'h00000, 16'h0012); // RETURN at PC=0
        reset_dut();
        check_stkptr(5'h00, 1'b0, 1'b0);

        // Execute RETURN (underflow)
        step_n_instr(1);
        // After underflow, STKUNF should be set, SP should become 31? Or stay 0?
        // PIC18 behavior: on underflow, STKUNF flag is set, SP is not decremented below 0.
        // Actually, PIC18 decrements SP and then checks. If SP was 0, it becomes 31 (wraps).
        // But STKUNF is set. Let's check specification: "Stack overflow and underflow flags are maintained."
        // We'll check that STKUNF is set.
        check_stkptr(5'h00, 1'b0, 1'b1); // Expect STKUNF=1, SP may wrap to 31 or stay 0 depending on implementation
        // Actually, typical PIC18: SP decrements first, so 0->31, and STKUNF set.
        // We'll check for STKUNF=1. SP value may be implementation-specific.
        // Let's just verify STKUNF is set.
        if (read_dmem(aSTKPTR[DSIZ-1:0])[6] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack underflow flag not set after pop on empty stack");
        end
        $display("test_stack_pop: Underflow flag correctly set.");
    endtask

    // =========================================================================
    // Test: stack_write_stkptr
    // =========================================================================
    task automatic test_stack_write_stkptr();
        logic [7:0] stkptr_val;
        $display("Running test_stack_write_stkptr...");

        // Write to STKPTR via MOVWF (move WREG to file register)
        // We need to set WREG first, then write to STKPTR.
        init_mem();
        // MOVLW 0x05 (WREG = 0x05)
        load_instr(20'h00000, 16'h0E05);
        // MOVWF aSTKPTR (write WREG to STKPTR)
        // MOVWF opcode: 0x6E kk, where kk is file register address low byte
        load_instr(20'h00001, {8'h6E, aSTKPTR[7:0]});
        // NOP
        load_instr(20'h00002, 16'h0000);

        reset_dut();

        // Execute MOVLW
        step_instr();
        // Execute MOVWF to STKPTR
        step_instr();
        // Check STKPTR value
        stkptr_val = read_dmem(aSTKPTR[DSIZ-1:0]);
        if (stkptr_val[4:0] !== 5'h05) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Direct write to STKPTR failed. Expected SP=5, got %0d", stkptr_val[4:0]);
        end

        // Write to STKPTR with STKFUL and STKUNF bits set
        // MOVLW 0xC0 (STKFUL=1, STKUNF=1)
        load_instr(20'h00003, 16'h0EC0);
        load_instr(20'h00004, {8'h6E, aSTKPTR[7:0]});
        step_instr(); // MOVLW
        step_instr(); // MOVWF
        stkptr_val = read_dmem(aSTKPTR[DSIZ-1:0]);
        if (stkptr_val[7] !== 1'b1 || stkptr_val[6] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Direct write to STKPTR flags failed. Expected STKFUL=1, STKUNF=1, got %b", stkptr_val[7:6]);
        end

        // Clear flags by writing 0
        load_instr(20'h00005, 16'h0E00);
        load_instr(20'h00006, {8'h6E, aSTKPTR[7:0]});
        step_instr();
        step_instr();
        stkptr_val = read_dmem(aSTKPTR[DSIZ-1:0]);
        if (stkptr_val[7:6] !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Direct write to clear STKPTR flags failed.");
        end

        $display("test_stack_write_stkptr: Passed.");
    endtask

    // =========================================================================
    // Test: stack_write_tos
    // =========================================================================
    task automatic test_stack_write_tos();
        logic [7:0] tosl, tosh, tosu;
        $display("Running test_stack_write_tos...");

        // Write to TOSL, TOSH, TOSU via MOVWF
        init_mem();
        // MOVLW 0xAA -> WREG
        load_instr(20'h00000, 16'h0EAA);
        // MOVWF aTOSL
        load_instr(20'h00001, {8'h6E, aTOSL[7:0]});
        // MOVLW 0xBB -> WREG
        load_instr(20'h00002, 16'h0EBB);
        // MOVWF aTOSH
        load_instr(20'h00003, {8'h6E, aTOSH[7:0]});
        // MOVLW 0x0C -> WREG (TOSU only uses 5 bits)
        load_instr(20'h00004, 16'h0E0C);
        // MOVWF aTOSU
        load_instr(20'h00005, {8'h6E, aTOSU[7:0]});

        reset_dut();

        step_instr(); // MOVLW 0xAA
        step_instr(); // MOVWF TOSL
        step_instr(); // MOVLW 0xBB
        step_instr(); // MOVWF TOSH
        step_instr(); // MOVLW 0x0C
        step_instr(); // MOVWF TOSU

        tosl = read_dmem(aTOSL[DSIZ-1:0]);
        tosh = read_dmem(aTOSH[DSIZ-1:0]);
        tosu = read_dmem(aTOSU[DSIZ-1:0]);

        if (tosl !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Direct write to TOSL failed. Expected 0xAA, got 0x%02X", tosl);
        end
        if (tosh !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Direct write to TOSH failed. Expected 0xBB, got 0x%02X", tosh);
        end
        if (tosu[4:0] !== 5'h0C) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Direct write to TOSU failed. Expected 0x0C, got 0x%02X", tosu[4:0]);
        end

        $display("test_stack_write_tos: Passed.");
    endtask

    // =========================================================================
    // Test: stack_overflow
    // =========================================================================
    task automatic test_stack_overflow();
        logic [7:0] stkptr_val;
        $display("Running test_stack_overflow...");

        // Set SP to 31 via direct write, then perform CALL to trigger overflow
        init_mem();
        // MOVLW 0x1F (SP=31)
        load_instr(20'h00000, 16'h0E1F);
        // MOVWF aSTKPTR
        load_instr(20'h00001, {8'h6E, aSTKPTR[7:0]});
        // CALL 0x000100
        load_instr(20'h00002, 16'hEC00);
        load_instr(20'h00003, 16'hF001);
        // At 0x000100: NOP
        load_instr(20'h00100, 16'h0000);

        reset_dut();

        // Set SP=31
        step_instr(); // MOVLW
        step_instr(); // MOVWF STKPTR
        stkptr_val = read_dmem(aSTKPTR[DSIZ-1:0]);
        if (stkptr_val[4:0] !== 5'h1F) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Failed to set SP=31 for overflow test.");
        end

        // Execute CALL (should cause overflow)
        step_n_instr(2);
        stkptr_val = read_dmem(aSTKPTR[DSIZ-1:0]);
        // After overflow, STKFUL should be set
        if (stkptr_val[7] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack overflow flag (STKFUL) not set after CALL with SP=31.");
        end
        // SP may wrap to 0 or stay 31 depending on implementation
        $display("test_stack_overflow: Overflow flag correctly set. STKPTR=0x%02X", stkptr_val);
    endtask

    // =========================================================================
    // Test: stack_underflow
    // =========================================================================
    task automatic test_stack_underflow();
        logic [7:0] stkptr_val;
        $display("Running test_stack_underflow...");

        // Execute RETURN when SP=0 to trigger underflow
        init_mem();
        // RETURN
        load_instr(20'h00000, 16'h0012);
        // NOP (after return)
        load_instr(20'h00001, 16'h0000);

        reset_dut();
        // Ensure SP=0
        stkptr_val = read_dmem(aSTKPTR[DSIZ-1:0]);
        if (stkptr_val[4:0] !== 5'h00) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Initial SP not 0 for underflow test.");
        end

        // Execute RETURN (underflow)
        step_instr();
        stkptr_val = read_dmem(aSTKPTR[DSIZ-1:0]);
        if (stkptr_val[6] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack underflow flag (STKUNF) not set after RETURN with SP=0.");
        end
        $display("test_stack_underflow: Underflow flag correctly set. STKPTR=0x%02X", stkptr_val);

        // Test that underflow flag can be cleared by software
        // MOVLW 0x00
        load_instr(20'h00002, 16'h0E00);
        // MOVWF aSTKPTR
        load_instr(20'h00003, {8'h6E, aSTKPTR[7:0]});
        step_instr(); // MOVLW
        step_instr(); // MOVWF
        stkptr_val = read_dmem(aSTKPTR[DSIZ-1:0]);
        if (stkptr_val[6] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Failed to clear STKUNF flag via software.");
        end
        $display("test_stack_underflow: STKUNF flag cleared successfully.");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;

        init_mem();

        // Release reset
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        // Run all tests
        test_stack_push();
        test_stack_pop();
        test_stack_write_stkptr();
        test_stack_write_tos();
        test_stack_overflow();
        test_stack_underflow();

        $display("PASS: [REQ_STACK_OPERATIONS]");
        $finish;
    end

endmodule
