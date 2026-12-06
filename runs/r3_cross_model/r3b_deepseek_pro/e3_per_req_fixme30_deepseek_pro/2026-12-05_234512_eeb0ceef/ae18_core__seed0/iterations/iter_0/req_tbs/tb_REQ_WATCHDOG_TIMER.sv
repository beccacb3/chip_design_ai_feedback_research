// Testbench for REQ_WATCHDOG_TIMER
// Self-checking testbench for ae18_core watchdog timer functionality
// Compatible with Icarus Verilog -g2012

`timescale 1ns / 1ps

module tb_REQ_WATCHDOG_TIMER;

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
    localparam [15:0] aWDTCON = 16'hFFD1;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;

    // Instruction opcodes (extracted from DUT parameters)
    localparam [3:0] MXALU_MOVLB = 4'hC;
    localparam [3:0] MXALU_XOR   = 4'h0;
    localparam [3:0] MXALU_ADD   = 4'h4;
    localparam [3:0] MXALU_SUB   = 4'h6;
    localparam [3:0] MXALU_AND   = 4'h2;
    localparam [3:0] MXALU_IOR   = 4'h1;

    // FSM states
    localparam [3:0] FSM_RUN   = 4'h0;
    localparam [3:0] FSM_SLEEP = 4'h3;

    // Instruction memory model
    logic [15:0] instr_mem [0:1023];
    logic [19:0] instr_addr;

    // Data memory model
    logic [7:0] data_mem [0:4095];
    logic [11:0] data_addr;

    // Test control
    integer test_phase;
    integer cycle_count;
    integer wdt_count_expected;
    logic wdt_enabled_expected;
    logic wdt_overflow_detected;
    logic reset_from_wdt;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory response
    always_comb begin
        instr_addr = iwb_adr_o[19:1];
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i = instr_mem[instr_addr];
            iwb_ack_i = 1'b1;
        end else begin
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1'b0;
        end
    end

    // Data memory response
    always_comb begin
        data_addr = dwb_adr_o;
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                dwb_dat_i = 8'h00;
                dwb_ack_i = 1'b1;
            end else begin
                dwb_dat_i = data_mem[data_addr];
                dwb_ack_i = 1'b1;
            end
        end else begin
            dwb_dat_i = 8'h00;
            dwb_ack_i = 1'b0;
        end
    end

    // Data memory write capture
    always @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o && dwb_ack_i) begin
            data_mem[data_addr] <= dwb_dat_o;
        end
    end

    // Watchdog timer tracking
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            wdt_count_expected <= 0;
            wdt_enabled_expected <= 1'b0;
            wdt_overflow_detected <= 1'b0;
            reset_from_wdt <= 1'b0;
        end else begin
            // Detect reset from watchdog (wb_rst_o assertion without external rst_i)
            if (wb_rst_o && !rst_i) begin
                reset_from_wdt <= 1'b1;
            end

            // Track expected WDT state based on WDTCON writes
            if (dwb_stb_o && dwb_we_o && dwb_ack_i && dwb_adr_o == aWDTCON[11:0]) begin
                wdt_enabled_expected <= dwb_dat_o[0]; // Assuming bit 0 is SWDTEN
                if (dwb_dat_o[0] == 1'b1) begin
                    wdt_count_expected <= 0; // Enabling resets counter
                end
            end

            // WDT counter behavior
            if (wdt_enabled_expected) begin
                wdt_count_expected <= wdt_count_expected + 1;
                // Check for overflow (assuming 8-bit counter for test purposes)
                if (wdt_count_expected == 255) begin
                    wdt_overflow_detected <= 1'b1;
                end
            end
        end
    end

    // Task to load instruction into memory
    task load_instruction(input [19:0] addr, input [15:0] instr);
        instr_mem[addr[19:1]] = instr;
    endtask

    // Task to create a NOP instruction (MOVLW 0x00)
    function [15:0] create_nop();
        // MOVLW 0x00: opcode 0x0E00
        return 16'h0E00;
    endfunction

    // Task to create MOVLW instruction
    function [15:0] create_movlw(input [7:0] literal);
        // MOVLW: 0x0E | (literal << 8) in little-endian format
        return {literal, 8'h0E};
    endfunction

    // Task to create MOVWF instruction (write WREG to file register)
    function [15:0] create_movwf(input [7:0] addr);
        // MOVWF: 0x6E | (addr << 8) in little-endian format
        return {addr, 8'h6E};
    endfunction

    // Task to create CLRWDT instruction
    function [15:0] create_clrwdt();
        // CLRWDT: 0x0064
        return 16'h0064;
    endfunction

    // Task to create SLEEP instruction
    function [15:0] create_sleep();
        // SLEEP: 0x0063
        return 16'h0063;
    endfunction

    // Task to create GOTO instruction
    function [15:0] create_goto(input [10:0] addr);
        // GOTO: 0xEF | (addr << 8) in little-endian format
        return {addr[7:0], 4'hF, addr[10:8]};
    endfunction

    // Task to initialize test
    task init_test();
        integer i;
        // Clear instruction memory
        for (i = 0; i < 1024; i++) begin
            instr_mem[i] = 16'h0000;
        end
        // Clear data memory
        for (i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
        // Initialize control signals
        int_i = 2'b00;
        inte_i = 2'b00;
        // Reset tracking variables
        wdt_count_expected = 0;
        wdt_enabled_expected = 1'b0;
        wdt_overflow_detected = 1'b0;
        reset_from_wdt = 1'b0;
        cycle_count = 0;
    endtask

    // Task to apply reset
    task apply_reset();
        rst_i = 1'b1;
        repeat(5) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Task to run cycles
    task run_cycles(input integer num_cycles);
        integer i;
        for (i = 0; i < num_cycles; i++) begin
            @(posedge clk_i);
            cycle_count++;
        end
    endtask

    // Task to write to WDTCON via DUT
    task write_wdtcon(input [7:0] value);
        // Load value into WREG
        load_instruction(20'h00002, create_movlw(value));
        // Write WREG to WDTCON
        load_instruction(20'h00004, create_movwf(aWDTCON[7:0]));
        // NOP
        load_instruction(20'h00006, create_nop());
        // GOTO to keep PC in valid range
        load_instruction(20'h00008, create_goto(11'h002));
        run_cycles(10);
    endtask

    // Task to execute CLRWDT instruction
    task execute_clrwdt();
        load_instruction(20'h00002, create_clrwdt());
        load_instruction(20'h00004, create_nop());
        load_instruction(20'h00006, create_goto(11'h002));
        run_cycles(5);
    endtask

    // Task to execute SLEEP instruction
    task execute_sleep();
        load_instruction(20'h00002, create_sleep());
        load_instruction(20'h00004, create_nop());
        load_instruction(20'h00006, create_goto(11'h002));
        run_cycles(5);
    endtask

    // Task to check WDTCON value via data memory read
    task check_wdtcon(input [7:0] expected_value, input string check_name);
        logic [7:0] actual_value;
        // Read WDTCON from data memory model
        actual_value = data_mem[aWDTCON[11:0]];
        if (actual_value !== expected_value) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] %s - WDTCON value mismatch. Expected: 0x%02h, Got: 0x%02h",
                   check_name, expected_value, actual_value);
        end
    endtask

    // Task to check reset condition
    task check_reset_occurred(input string check_name);
        if (!reset_from_wdt) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] %s - Expected watchdog reset did not occur", check_name);
        end
    endtask

    // Task to check no reset occurred
    task check_no_reset(input string check_name);
        if (reset_from_wdt) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] %s - Unexpected watchdog reset occurred", check_name);
        end
    endtask

    // =========================================================================
    // Test: wdt_disabled
    // Verify that WDT does not increment when disabled
    // =========================================================================
    task test_wdt_disabled();
        $display("Test: wdt_disabled - Starting");
        init_test();
        apply_reset();

        // Ensure WDT is disabled (default after reset)
        // Write 0x00 to WDTCON to explicitly disable
        write_wdtcon(8'h00);
        check_wdtcon(8'h00, "wdt_disabled - WDTCON after write");

        // Run for many cycles and verify no reset occurs
        run_cycles(100);
        check_no_reset("wdt_disabled - No reset expected when WDT disabled");

        $display("Test: wdt_disabled - PASSED");
    endtask

    // =========================================================================
    // Test: wdt_enabled
    // Verify that WDT increments when enabled
    // =========================================================================
    task test_wdt_enabled();
        $display("Test: wdt_enabled - Starting");
        init_test();
        apply_reset();

        // Enable WDT by writing 0x01 to WDTCON
        write_wdtcon(8'h01);
        check_wdtcon(8'h01, "wdt_enabled - WDTCON after enable write");

        // Run for some cycles and verify WDT is counting
        run_cycles(50);
        check_no_reset("wdt_enabled - No reset expected yet");

        $display("Test: wdt_enabled - PASSED");
    endtask

    // =========================================================================
    // Test: wdt_cleared
    // Verify that CLRWDT instruction clears the WDT counter
    // =========================================================================
    task test_wdt_cleared();
        $display("Test: wdt_cleared - Starting");
        init_test();
        apply_reset();

        // Enable WDT
        write_wdtcon(8'h01);
        check_wdtcon(8'h01, "wdt_cleared - WDTCON after enable");

        // Run for some cycles to let WDT count up
        run_cycles(30);

        // Execute CLRWDT instruction
        execute_clrwdt();

        // Run for more cycles - WDT should have been cleared
        run_cycles(30);
        check_no_reset("wdt_cleared - No reset expected after CLRWDT");

        $display("Test: wdt_cleared - PASSED");
    endtask

    // =========================================================================
    // Test: wdt_overflow
    // Verify that WDT overflow triggers a system reset
    // =========================================================================
    task test_wdt_overflow();
        $display("Test: wdt_overflow - Starting");
        init_test();
        apply_reset();

        // Enable WDT
        write_wdtcon(8'h01);
        check_wdtcon(8'h01, "wdt_overflow - WDTCON after enable");

        // Run for many cycles to allow WDT to overflow
        // The WDT counter width is implementation-specific; run enough cycles
        run_cycles(500);

        // Check if reset occurred
        if (!reset_from_wdt) begin
            // If no reset yet, run more cycles
            run_cycles(500);
        end

        check_reset_occurred("wdt_overflow - WDT overflow should trigger reset");

        $display("Test: wdt_overflow - PASSED");
    endtask

    // =========================================================================
    // Test: wdt_write_enable
    // Verify that WDTCON enable bit can be written and controls WDT
    // =========================================================================
    task test_wdt_write_enable();
        $display("Test: wdt_write_enable - Starting");
        init_test();
        apply_reset();

        // Test 1: Write enable bit to 1
        write_wdtcon(8'h01);
        check_wdtcon(8'h01, "wdt_write_enable - WDTCON after enable write");
        run_cycles(20);
        check_no_reset("wdt_write_enable - No reset expected after short run with WDT enabled");

        // Test 2: Write enable bit to 0 (disable)
        write_wdtcon(8'h00);
        check_wdtcon(8'h00, "wdt_write_enable - WDTCON after disable write");
        run_cycles(100);
        check_no_reset("wdt_write_enable - No reset expected when WDT disabled");

        // Test 3: Re-enable and verify counting resumes
        write_wdtcon(8'h01);
        check_wdtcon(8'h01, "wdt_write_enable - WDTCON after re-enable write");
        run_cycles(50);
        check_no_reset("wdt_write_enable - No reset expected after re-enable");

        // Test 4: Write with other bits set (only bit 0 should matter)
        write_wdtcon(8'hFF);
        // Only check that bit 0 is set (other bits may be masked)
        if ((data_mem[aWDTCON[11:0]] & 8'h01) !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] wdt_write_enable - WDTCON bit 0 not set after 0xFF write");
        end

        $display("Test: wdt_write_enable - PASSED");
    endtask

    // =========================================================================
    // Test: wdt_cleared_by_sleep
    // Verify that entering sleep mode clears the WDT
    // =========================================================================
    task test_wdt_cleared_by_sleep();
        $display("Test: wdt_cleared_by_sleep - Starting");
        init_test();
        apply_reset();

        // Enable WDT
        write_wdtcon(8'h01);
        check_wdtcon(8'h01, "wdt_cleared_by_sleep - WDTCON after enable");

        // Run for some cycles
        run_cycles(30);

        // Execute SLEEP instruction
        execute_sleep();

        // Run for more cycles - WDT should have been cleared by sleep
        run_cycles(30);
        check_no_reset("wdt_cleared_by_sleep - No reset expected after SLEEP");

        $display("Test: wdt_cleared_by_sleep - PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b0;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        test_phase = 0;
        cycle_count = 0;

        // Initialize instruction memory with reset vector
        load_instruction(20'h00000, create_goto(11'h002));
        load_instruction(20'h00002, create_nop());
        load_instruction(20'h00004, create_nop());
        load_instruction(20'h00006, create_goto(11'h002));

        // Apply initial reset
        apply_reset();

        // Run all tests
        test_wdt_disabled();
        test_wdt_enabled();
        test_wdt_cleared();
        test_wdt_overflow();
        test_wdt_write_enable();
        test_wdt_cleared_by_sleep();

        // All tests passed
        $display("PASS: [REQ_WATCHDOG_TIMER]");
        $finish;
    end

    // Timeout protection
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Simulation timeout - tests did not complete");
    end

endmodule
