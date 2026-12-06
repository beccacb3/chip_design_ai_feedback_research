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

    // Special function register addresses (from DUT parameters)
    localparam [15:0] aWDTCON = 16'hFFD1;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;

    // Instruction opcodes
    // MOVLW k:  0000 1110 kkkk kkkk  (0x0Ekk)
    // MOVWF f:  0110 111a ffff ffff  (0x6E?? or 0x6F??)
    // CLRWDT:   0000 0000 0000 0100  (0x0004)
    // SLEEP:    0000 0000 0000 0011  (0x0003)
    // GOTO k:   1110 1111 kkkk kkkk  (0xEFkk) - 2-word instruction
    // BSF f,b:  1000 bbba ffff ffff
    // BCF f,b:  1001 bbba ffff ffff
    // NOP:      0000 0000 0000 0000  (0x0000)
    // RETURN:   0000 0000 0000 0010  (0x0002)

    // Instruction memory model
    localparam IMEM_SIZE = 256;
    logic [15:0] imem [0:IMEM_SIZE-1];

    // Data memory model
    localparam DMEM_SIZE = 4096;
    logic [7:0] dmem [0:DMEM_SIZE-1];

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // Wishbone response generation - Instruction bus
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= imem[iwb_adr_o[7:0]];
            end else begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // Wishbone response generation - Data bus
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end else begin
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_ack_i <= 1'b1;
                if (dwb_we_o) begin
                    dmem[dwb_adr_o] <= dwb_dat_o;
                end
                dwb_dat_i <= dmem[dwb_adr_o];
            end else begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // Interrupt inputs - tied off
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            int_i <= 2'b00;
            inte_i <= 2'b00;
        end
    end

    // =========================================================================
    // Helper Tasks
    // =========================================================================

    // Initialize all memories to known state
    task automatic init_memory;
        integer i;
        for (i = 0; i < IMEM_SIZE; i++) begin
            imem[i] = 16'h0000; // NOP
        end
        for (i = 0; i < DMEM_SIZE; i++) begin
            dmem[i] = 8'h00;
        end
    endtask

    // Load a 16-bit instruction at a given byte address offset
    task automatic load_instr(input [7:0] addr, input [15:0] instr);
        imem[addr] = instr;
    endtask

    // Set a data memory location directly (for preloading expected values)
    task automatic set_dmem(input [11:0] addr, input [7:0] data);
        dmem[addr] = data;
    endtask

    // Apply reset sequence and wait for stabilization
    task automatic apply_reset;
        rst_i <= 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(10) @(posedge clk_i);
    endtask

    // Wait for a specified number of clock cycles
    task automatic wait_cycles(input integer n);
        repeat(n) @(posedge clk_i);
    endtask

    // Check wb_rst_o against expected value
    task automatic check_wb_rst_o(input logic expected, input string msg);
        if (wb_rst_o !== expected) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] %s - wb_rst_o expected %b, got %b", msg, expected, wb_rst_o);
        end
    endtask

    // Check WDTCON value in data memory shadow
    task automatic check_wdtcon(input logic [7:0] expected, input string msg);
        logic [7:0] actual;
        actual = dmem[aWDTCON[11:0]];
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] %s - WDTCON expected 0x%02h, got 0x%02h", msg, expected, actual);
        end
    endtask

    // Load a standard program that writes a value to WDTCON then loops
    // This is used by multiple tests to enable/disable/configure the watchdog
    task automatic load_wdtcon_write_program(input [7:0] value);
        // MOVLW <value>
        load_instr(8'h00, 16'h0E00 | {8'h00, value});
        // MOVWF 0xD1 (aWDTCON in access bank, low byte of 0xFFD1)
        load_instr(8'h01, 16'h6ED1);
        // NOP
        load_instr(8'h02, 16'h0000);
        // GOTO 0x0002 (infinite loop at NOP)
        load_instr(8'h03, 16'hEF02);
        load_instr(8'h04, 16'hF002);
    endtask

    // =========================================================================
    // Test: wdt_disabled
    // Verify that when watchdog is explicitly disabled (SWDTEN=0),
    // no reset occurs even after many cycles.
    // =========================================================================
    task automatic test_wdt_disabled;
        string test_name = "wdt_disabled";
        $display("Running test: %s", test_name);

        init_memory();
        apply_reset();

        // Explicitly disable the watchdog by writing 0x00 to WDTCON
        load_wdtcon_write_program(8'h00);

        // Run for many cycles - watchdog should NOT trigger reset
        wait_cycles(500);

        // wb_rst_o must remain deasserted
        check_wb_rst_o(1'b0, $sformatf("%s - wb_rst_o should be deasserted when WDT disabled", test_name));

        $display("PASS: test_%s", test_name);
    endtask

    // =========================================================================
    // Test: wdt_write_enable
    // Verify that WDTCON can be written with different values and
    // the written value is observable in the data memory.
    // =========================================================================
    task automatic test_wdt_write_enable;
        string test_name = "wdt_write_enable";
        $display("Running test: %s", test_name);

        // Test 1: Write 0x55
        init_memory();
        apply_reset();
        load_wdtcon_write_program(8'h55);
        wait_cycles(50);
        check_wdtcon(8'h55, $sformatf("%s - WDTCON should be 0x55 after write", test_name));

        // Test 2: Write 0xAA
        init_memory();
        apply_reset();
        load_wdtcon_write_program(8'hAA);
        wait_cycles(50);
        check_wdtcon(8'hAA, $sformatf("%s - WDTCON should be 0xAA after write", test_name));

        // Test 3: Write 0x00 (disable)
        init_memory();
        apply_reset();
        load_wdtcon_write_program(8'h00);
        wait_cycles(50);
        check_wdtcon(8'h00, $sformatf("%s - WDTCON should be 0x00 after write", test_name));

        // Test 4: Write 0x01 (enable only SWDTEN bit)
        init_memory();
        apply_reset();
        load_wdtcon_write_program(8'h01);
        wait_cycles(50);
        check_wdtcon(8'h01, $sformatf("%s - WDTCON should be 0x01 after write", test_name));

        $display("PASS: test_%s", test_name);
    endtask

    // =========================================================================
    // Test: wdt_enabled
    // Verify that watchdog can be enabled by writing SWDTEN=1 to WDTCON,
    // and that it starts counting (eventually leading to overflow).
    // =========================================================================
    task automatic test_wdt_enabled;
        string test_name = "wdt_enabled";
        $display("Running test: %s", test_name);

        init_memory();
        apply_reset();

        // Enable watchdog by writing 0x01 to WDTCON
        load_wdtcon_write_program(8'h01);

        // Run for some cycles to allow the write to take effect
        wait_cycles(50);

        // Verify WDTCON was written correctly
        check_wdtcon(8'h01, $sformatf("%s - WDTCON should be 0x01 after enable write", test_name));

        // The watchdog is now enabled and counting.
        // We don't check for immediate reset here; that's covered by wdt_overflow test.
        // This test just verifies the enable mechanism works.

        $display("PASS: test_%s", test_name);
    endtask

    // =========================================================================
    // Test: wdt_cleared
    // Verify that CLRWDT instruction prevents watchdog overflow by
    // clearing the timer. The program periodically executes CLRWDT.
    // =========================================================================
    task automatic test_wdt_cleared;
        string test_name = "wdt_cleared";
        $display("Running test: %s", test_name);

        init_memory();
        apply_reset();

        // Program:
        // 0x00: MOVLW 0x01        (enable WDT)
        // 0x01: MOVWF 0xD1        (write to WDTCON)
        // 0x02: CLRWDT            (clear watchdog timer)
        // 0x03: GOTO 0x0002       (loop back to CLRWDT)
        // 0x04: (second word)

        load_instr(8'h00, 16'h0E01);  // MOVLW 0x01
        load_instr(8'h01, 16'h6ED1);  // MOVWF 0xD1 (WDTCON)
        load_instr(8'h02, 16'h0004);  // CLRWDT
        load_instr(8'h03, 16'hEF02);  // GOTO 0x0002
        load_instr(8'h04, 16'hF002);  // second word

        // Run for many cycles - CLRWDT should prevent overflow
        wait_cycles(1000);

        // wb_rst_o must remain deasserted because CLRWDT keeps clearing the timer
        check_wb_rst_o(1'b0, $sformatf("%s - wb_rst_o should be deasserted when CLRWDT is executed", test_name));

        $display("PASS: test_%s", test_name);
    endtask

    // =========================================================================
    // Test: wdt_cleared_by_sleep
    // Verify that entering sleep mode clears the watchdog timer,
    // preventing overflow even though the WDT is enabled.
    // =========================================================================
    task automatic test_wdt_cleared_by_sleep;
        string test_name = "wdt_cleared_by_sleep";
        $display("Running test: %s", test_name);

        init_memory();
        apply_reset();

        // Program:
        // 0x00: MOVLW 0x01        (enable WDT)
        // 0x01: MOVWF 0xD1        (write to WDTCON)
        // 0x02: SLEEP             (enter sleep mode - clears WDT per spec)
        // 0x03: NOP               (after wake-up, if any)
        // 0x04: GOTO 0x0003       (loop)

        load_instr(8'h00, 16'h0E01);  // MOVLW 0x01
        load_instr(8'h01, 16'h6ED1);  // MOVWF 0xD1 (WDTCON)
        load_instr(8'h02, 16'h0003);  // SLEEP
        load_instr(8'h03, 16'h0000);  // NOP
        load_instr(8'h04, 16'hEF03);  // GOTO 0x0003
        load_instr(8'h05, 16'hF003);  // second word

        // Run for many cycles
        wait_cycles(1000);

        // wb_rst_o must remain deasserted because SLEEP clears the WDT
        check_wb_rst_o(1'b0, $sformatf("%s - wb_rst_o should be deasserted after SLEEP clears WDT", test_name));

        $display("PASS: test_%s", test_name);
    endtask

    // =========================================================================
    // Test: wdt_overflow
    // Verify that when watchdog is enabled and NOT cleared, it eventually
    // overflows and triggers a system reset via wb_rst_o.
    // =========================================================================
    task automatic test_wdt_overflow;
        string test_name = "wdt_overflow";
        logic reset_detected;
        integer cycle_count;
        $display("Running test: %s", test_name);

        init_memory();
        apply_reset();

        // Enable watchdog with SWDTEN=1, no prescaler bits set (fastest timeout)
        load_wdtcon_write_program(8'h01);

        // Wait for the write to complete
        wait_cycles(20);

        // Now monitor for wb_rst_o assertion
        reset_detected = 1'b0;
        cycle_count = 0;

        // Wait up to 50000 cycles for reset (generous timeout)
        // Use while loop instead of for+break for Icarus Verilog compatibility
        while (cycle_count < 50000 && !reset_detected) begin
            @(posedge clk_i);
            if (wb_rst_o === 1'b1) begin
                reset_detected = 1'b1;
            end
            cycle_count = cycle_count + 1;
        end

        if (!reset_detected) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] %s - Watchdog overflow did not trigger wb_rst_o within 50000 cycles", test_name);
        end

        $display("PASS: test_%s (reset detected after %0d cycles)", test_name, cycle_count);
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
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;

        // Initialize memory
        init_memory();

        // Hold reset for a few cycles
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(10) @(posedge clk_i);

        $display("========================================");
        $display("Starting REQ_WATCHDOG_TIMER tests");
        $display("========================================");

        // Run all tests
        test_wdt_disabled();
        test_wdt_write_enable();
        test_wdt_enabled();
        test_wdt_cleared();
        test_wdt_cleared_by_sleep();
        test_wdt_overflow();

        $display("========================================");
        $display("PASS: [REQ_WATCHDOG_TIMER]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

    // Global simulation timeout
    initial begin
        #5000000;
        $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Simulation timeout - tests did not complete");
    end

endmodule
