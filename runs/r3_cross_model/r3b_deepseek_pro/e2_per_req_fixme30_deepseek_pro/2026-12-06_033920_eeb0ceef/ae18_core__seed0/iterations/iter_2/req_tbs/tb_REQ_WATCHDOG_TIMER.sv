// Testbench for REQ_WATCHDOG_TIMER
// Verifies the programmable watchdog timer functionality of ae18_core
// Covers: wdt_cleared, wdt_enabled, wdt_disabled, wdt_overflow, wdt_write_enable

`timescale 1ns / 1ps

module tb_REQ_WATCHDOG_TIMER;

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
        .wb_clk_o   (wb_clk_o),
        .wb_rst_o   (wb_rst_o),
        .iwb_adr_o  (iwb_adr_o),
        .iwb_dat_o  (iwb_dat_o),
        .iwb_stb_o  (iwb_stb_o),
        .iwb_we_o   (iwb_we_o),
        .iwb_sel_o  (iwb_sel_o),
        .dwb_adr_o  (dwb_adr_o),
        .dwb_dat_o  (dwb_dat_o),
        .dwb_stb_o  (dwb_stb_o),
        .dwb_we_o   (dwb_we_o),
        .iwb_dat_i  (iwb_dat_i),
        .iwb_ack_i  (iwb_ack_i),
        .dwb_dat_i  (dwb_dat_i),
        .dwb_ack_i  (dwb_ack_i),
        .int_i      (int_i),
        .inte_i     (inte_i),
        .clk_i      (clk_i),
        .rst_i      (rst_i)
    );

    // Special function register addresses (from DUT parameters)
    localparam [15:0] aWDTCON  = 16'hFFD1;
    localparam [15:0] aSTATUS  = 16'hFFD8;
    localparam [15:0] aWREG    = 16'hFFE8;
    localparam [15:0] aPCL     = 16'hFFF9;
    localparam [15:0] aPCLATH  = 16'hFFFA;
    localparam [15:0] aPCLATU  = 16'hFFFB;
    localparam [15:0] aSTKPTR  = 16'hFFFC;
    localparam [15:0] aTOSL    = 16'hFFFD;
    localparam [15:0] aTOSH    = 16'hFFFE;
    localparam [15:0] aTOSU    = 16'hFFFF;

    // Memory models
    logic [15:0] i_mem [0:1023];  // Instruction memory (word addressed)
    logic [7:0]  d_mem [0:4095];  // Data memory (byte addressed)

    // Test control
    integer      cycle_count;

    // Clock generation
    always #5 clk_i = ~clk_i;  // 100 MHz clock

    // Default input values
    initial begin
        clk_i = 0;
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        cycle_count = 0;
    end

    // Cycle counter
    always @(posedge clk_i) begin
        if (!rst_i) begin
            cycle_count <= cycle_count + 1;
        end
    end

    // Instruction memory response
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_ack_i <= 1'b1;
            iwb_dat_i <= i_mem[iwb_adr_o[ISIZ-1:1]];
        end else begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end
    end

    // Data memory response
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            dwb_ack_i <= 1'b1;
            if (dwb_we_o) begin
                d_mem[dwb_adr_o] <= dwb_dat_o;
                dwb_dat_i <= 8'h00;
            end else begin
                dwb_dat_i <= d_mem[dwb_adr_o];
            end
        end else begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end
    end

    // Initialize memory
    task init_memory;
        integer i;
        begin
            for (i = 0; i < 1024; i++) begin
                i_mem[i] = 16'h0000;
            end
            for (i = 0; i < 4096; i++) begin
                d_mem[i] = 8'h00;
            end
        end
    endtask

    // Load program sequence starting at address 0
    task load_program;
        input integer num_instrs;
        input logic [15:0] instrs [0:1023];
        integer i;
        begin
            for (i = 0; i < num_instrs; i++) begin
                i_mem[i] = instrs[i];
            end
        end
    endtask

    // Apply reset
    task apply_reset;
        begin
            rst_i = 1;
            repeat(10) @(posedge clk_i);
            rst_i = 0;
            repeat(5) @(posedge clk_i);
        end
    endtask

    // Wait for specific number of cycles
    task wait_cycles;
        input integer n;
        begin
            repeat(n) @(posedge clk_i);
        end
    endtask

    // Read data memory location
    function [7:0] read_dmem;
        input [15:0] addr;
        begin
            return d_mem[addr];
        end
    endfunction

    // Check if wb_rst_o is asserted (watchdog reset)
    task check_wdt_reset_asserted;
        input string scenario;
        begin
            if (wb_rst_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] %s: Expected wb_rst_o to be asserted (1) but got %b", scenario, wb_rst_o);
            end
        end
    endtask

    // Check if wb_rst_o is deasserted
    task check_wdt_reset_deasserted;
        input string scenario;
        begin
            if (wb_rst_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] %s: Expected wb_rst_o to be deasserted (0) but got %b", scenario, wb_rst_o);
            end
        end
    endtask

    // Check WDTCON register value
    task check_wdtcon;
        input [7:0] expected;
        input string scenario;
        begin
            if (read_dmem(aWDTCON) !== expected) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] %s: Expected WDTCON=0x%02h but got 0x%02h", scenario, expected, read_dmem(aWDTCON));
            end
        end
    endtask

    // Test: WDT Write Enable (WDTCON can be written)
    task test_wdt_write_enable;
        logic [15:0] program [0:5];
        begin
            $display("TEST: WDT Write Enable");
            init_memory();

            // Program to write to WDTCON
            // MOVLB 0x0F -> BSR = 0x0F
            // MOVLW 0x55 -> WREG = 0x55
            // MOVWF 0xD1 -> write 0x55 to WDTCON
            // GOTO self (infinite loop)
            program[0] = {8'h0C, 8'h0F};  // MOVLB 0x0F
            program[1] = {8'h0E, 8'h55};  // MOVLW 0x55
            program[2] = {8'h01, 8'hD1};  // MOVWF 0xD1 (WDTCON low address)
            program[3] = {8'hEF, 8'h03};  // GOTO 0x03
            program[4] = 16'h0000;        // NOP
            program[5] = 16'h0000;        // NOP

            load_program(6, program);

            apply_reset();

            // Wait for program to execute
            wait_cycles(20);

            // Check WDTCON value
            check_wdtcon(8'h55, "wdt_write_enable: WDTCON should be 0x55 after write");

            $display("  WDTCON write verified: 0x%02h", read_dmem(aWDTCON));
            $display("PASS: wdt_write_enable");
        end
    endtask

    // Test: WDT Disabled (when enable bit is 0, WDT does not cause reset)
    task test_wdt_disabled;
        logic [15:0] program [0:4];
        begin
            $display("TEST: WDT Disabled");
            init_memory();

            // Program to disable WDT and run for many cycles
            // MOVLB 0x0F
            // MOVLW 0x00  (clear all bits including SWDTEN)
            // MOVWF WDTCON
            // GOTO self
            program[0] = {8'h0C, 8'h0F};  // MOVLB 0x0F
            program[1] = {8'h0E, 8'h00};  // MOVLW 0x00 (disable WDT)
            program[2] = {8'h01, 8'hD1};  // MOVWF WDTCON
            program[3] = {8'hEF, 8'h03};  // GOTO 0x03
            program[4] = 16'h0000;        // NOP

            load_program(5, program);

            apply_reset();

            // Wait for many cycles (more than WDT timeout would be)
            wait_cycles(200);

            // Check that wb_rst_o is NOT asserted
            check_wdt_reset_deasserted("wdt_disabled: WDT should not trigger reset when disabled");

            // Check WDTCON is still 0x00
            check_wdtcon(8'h00, "wdt_disabled: WDTCON should remain 0x00");

            $display("PASS: wdt_disabled");
        end
    endtask

    // Test: WDT Enabled (when enable bit is 1, WDT increments)
    task test_wdt_enabled;
        logic [15:0] program [0:4];
        begin
            $display("TEST: WDT Enabled");
            init_memory();

            // Program to enable WDT and let it run
            // MOVLB 0x0F
            // MOVLW 0x01  (set SWDTEN bit)
            // MOVWF WDTCON
            // GOTO self
            program[0] = {8'h0C, 8'h0F};  // MOVLB 0x0F
            program[1] = {8'h0E, 8'h01};  // MOVLW 0x01 (enable WDT, SWDTEN=1)
            program[2] = {8'h01, 8'hD1};  // MOVWF WDTCON
            program[3] = {8'hEF, 8'h03};  // GOTO 0x03
            program[4] = 16'h0000;        // NOP

            load_program(5, program);

            apply_reset();

            // Wait for some cycles - WDT should be counting but not overflow yet
            wait_cycles(50);

            // Check that wb_rst_o is NOT asserted yet
            check_wdt_reset_deasserted("wdt_enabled: WDT should not trigger reset immediately");

            // Check WDTCON still has SWDTEN set
            if ((read_dmem(aWDTCON) & 8'h01) !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] wdt_enabled: SWDTEN bit should remain set, got 0x%02h", read_dmem(aWDTCON));
            end

            $display("PASS: wdt_enabled");
        end
    endtask

    // Test: WDT Cleared by CLRWDT instruction
    task test_wdt_cleared;
        logic [15:0] program [0:5];
        begin
            $display("TEST: WDT Cleared by CLRWDT");
            init_memory();

            // Program to enable WDT, then periodically clear it
            // MOVLB 0x0F
            // MOVLW 0x01  (enable WDT)
            // MOVWF WDTCON
            // loop:
            // CLRWDT
            // GOTO loop
            program[0] = {8'h0C, 8'h0F};  // MOVLB 0x0F
            program[1] = {8'h0E, 8'h01};  // MOVLW 0x01
            program[2] = {8'h01, 8'hD1};  // MOVWF WDTCON
            program[3] = 16'h0064;        // CLRWDT (0x0064)
            program[4] = {8'hEF, 8'h03};  // GOTO 0x03 (loop to CLRWDT)
            program[5] = 16'h0000;        // NOP

            load_program(6, program);

            apply_reset();

            // Wait for many cycles - WDT should be cleared periodically
            wait_cycles(500);

            // Check that wb_rst_o is NOT asserted
            check_wdt_reset_deasserted("wdt_cleared: WDT should not trigger reset when cleared by CLRWDT");

            $display("PASS: wdt_cleared");
        end
    endtask

    // Test: WDT Cleared by SLEEP instruction
    task test_wdt_cleared_sleep;
        logic [15:0] program [0:6];
        begin
            $display("TEST: WDT Cleared by SLEEP");
            init_memory();

            // Program to enable WDT, then enter SLEEP mode
            // MOVLB 0x0F
            // MOVLW 0x01  (enable WDT)
            // MOVWF WDTCON
            // SLEEP
            // NOP (after wake)
            // GOTO self
            program[0] = {8'h0C, 8'h0F};  // MOVLB 0x0F
            program[1] = {8'h0E, 8'h01};  // MOVLW 0x01
            program[2] = {8'h01, 8'hD1};  // MOVWF WDTCON
            program[3] = 16'h0063;        // SLEEP (0x0063)
            program[4] = 16'h0000;        // NOP (after wake)
            program[5] = {8'hEF, 8'h05};  // GOTO 0x05
            program[6] = 16'h0000;        // NOP

            load_program(7, program);

            apply_reset();

            // Wait for some cycles - core should enter sleep, WDT cleared
            wait_cycles(100);

            // Check that wb_rst_o is NOT asserted
            check_wdt_reset_deasserted("wdt_cleared_sleep: WDT should not trigger reset when cleared by SLEEP");

            $display("PASS: wdt_cleared_sleep");
        end
    endtask

    // Test: WDT Overflow triggers system reset
    task test_wdt_overflow;
        logic [15:0] program [0:4];
        integer overflow_detected;
        integer w;
        begin
            $display("TEST: WDT Overflow");
            init_memory();

            // Program to enable WDT and let it overflow
            // MOVLB 0x0F
            // MOVLW 0x01  (enable WDT)
            // MOVWF WDTCON
            // GOTO self (infinite loop, no CLRWDT)
            program[0] = {8'h0C, 8'h0F};  // MOVLB 0x0F
            program[1] = {8'h0E, 8'h01};  // MOVLW 0x01
            program[2] = {8'h01, 8'hD1};  // MOVWF WDTCON
            program[3] = {8'hEF, 8'h03};  // GOTO 0x03
            program[4] = 16'h0000;        // NOP

            load_program(5, program);

            apply_reset();

            overflow_detected = 0;

            // Wait for WDT to overflow (may take many cycles)
            for (w = 0; w < 5000; w = w + 1) begin
                @(posedge clk_i);
                if (wb_rst_o === 1'b1) begin
                    overflow_detected = 1;
                    $display("  WDT overflow detected at cycle %0d", cycle_count);
                    break;
                end
            end

            if (!overflow_detected) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] wdt_overflow: WDT did not trigger reset within 5000 cycles");
            end

            // After reset, wb_rst_o should eventually deassert
            wait_cycles(20);

            if (wb_rst_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] wdt_overflow: wb_rst_o should deassert after WDT reset, got %b", wb_rst_o);
            end

            $display("PASS: wdt_overflow");
        end
    endtask

    // Test: WDT is cleared by external reset
    task test_wdt_reset_clear;
        logic [15:0] program [0:4];
        begin
            $display("TEST: WDT Cleared by External Reset");
            init_memory();

            // Program to enable WDT
            // MOVLB 0x0F
            // MOVLW 0x01
            // MOVWF WDTCON
            // GOTO self
            program[0] = {8'h0C, 8'h0F};  // MOVLB 0x0F
            program[1] = {8'h0E, 8'h01};  // MOVLW 0x01
            program[2] = {8'h01, 8'hD1};  // MOVWF WDTCON
            program[3] = {8'hEF, 8'h03};  // GOTO 0x03
            program[4] = 16'h0000;        // NOP

            load_program(5, program);

            apply_reset();

            // Wait a bit for WDT to start counting
            wait_cycles(50);

            // Apply external reset
            rst_i = 1;
            wait_cycles(10);
            rst_i = 0;
            wait_cycles(10);

            // After external reset, WDT should be cleared/disabled
            check_wdt_reset_deasserted("wdt_reset_clear: WDT should be cleared after external reset");

            // Wait more cycles to ensure WDT doesn't overflow soon
            wait_cycles(200);
            check_wdt_reset_deasserted("wdt_reset_clear: WDT should not overflow after external reset");

            $display("PASS: wdt_reset_clear");
        end
    endtask

    // Main test sequence
    initial begin
        $display("========================================");
        $display("Starting REQ_WATCHDOG_TIMER tests");
        $display("========================================");

        // Initialize memory
        init_memory();

        // Run all tests
        test_wdt_write_enable();
        test_wdt_disabled();
        test_wdt_enabled();
        test_wdt_cleared();
        test_wdt_cleared_sleep();
        test_wdt_overflow();
        test_wdt_reset_clear();

        $display("========================================");
        $display("PASS: [REQ_WATCHDOG_TIMER]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog for the testbench itself
    initial begin
        #1000000;  // 1 ms timeout
        $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Testbench timeout - tests took too long");
    end

endmodule
