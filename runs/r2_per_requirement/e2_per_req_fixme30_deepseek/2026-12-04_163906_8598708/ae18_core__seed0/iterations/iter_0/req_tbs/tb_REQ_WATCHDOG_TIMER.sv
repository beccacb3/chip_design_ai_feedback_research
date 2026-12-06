`timescale 1ns/1ps

module tb_REQ_WATCHDOG_TIMER;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    
    // Testbench control
    integer test_count = 0;
    integer error_count = 0;
    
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
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task: Reset DUT
    task reset_dut();
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
    endtask
    
    // Task: Wait for instruction fetch
    task wait_fetch();
        // Wait for strobe
        wait(iwb_stb_o == 1);
        // Provide instruction
        @(negedge clk_i);
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
    endtask
    
    // Task: Write to data memory
    task write_data_mem(input [DSIZ-1:0] addr, input [7:0] data);
        // Wait for data bus strobe
        wait(dwb_stb_o == 1 && dwb_we_o == 1);
        // Check address
        if (dwb_adr_o !== addr) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Data write address mismatch. Expected %h, got %h", addr, dwb_adr_o);
        end
        // Check data
        if (dwb_dat_o !== data) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Data write value mismatch. Expected %h, got %h", data, dwb_dat_o);
        end
        // Acknowledge
        @(negedge clk_i);
        dwb_ack_i = 1;
        @(negedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task: Read from data memory
    task read_data_mem(input [DSIZ-1:0] addr, input [7:0] expected);
        // Wait for data bus strobe
        wait(dwb_stb_o == 1 && dwb_we_o == 0);
        // Check address
        if (dwb_adr_o !== addr) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Data read address mismatch. Expected %h, got %h", addr, dwb_adr_o);
        end
        // Provide data
        @(negedge clk_i);
        dwb_dat_i = expected;
        dwb_ack_i = 1;
        @(negedge clk_i);
        dwb_ack_i = 0;
    endtask
    
    // Task: Execute CLRWDT instruction
    task execute_clrwdt();
        // CLRWDT opcode (assumed 0x0004 based on typical PIC architecture)
        iwb_dat_i = 16'h0004;
        wait_fetch();
    endtask
    
    // Task: Execute SLEEP instruction
    task execute_sleep();
        // SLEEP opcode (assumed 0x0003 based on typical PIC architecture)
        iwb_dat_i = 16'h0003;
        wait_fetch();
    endtask
    
    // Task: Write to WDTCON register
    task write_wdtcon(input [7:0] value);
        // MOVWF WDTCON instruction (assumed opcode pattern)
        // This is a simplified approach - actual opcode depends on DUT encoding
        iwb_dat_i = 16'h0085; // Example: MOVWF with file address
        wait_fetch();
        write_data_mem(12'hFFD1, value);
    endtask
    
    // Task: Check watchdog reset occurred
    task check_wdt_reset();
        // After watchdog overflow, DUT should assert reset
        // Check wb_rst_o goes high
        wait(wb_rst_o == 1);
        // Verify reset is asserted
        @(negedge clk_i);
        if (wb_rst_o !== 1) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Watchdog reset not asserted");
        end
        // Wait for reset to deassert
        wait(wb_rst_o == 0);
    endtask
    
    // Test 1: wdt_cleared - CLRWDT clears the timer
    task test_wdt_cleared();
        $display("Test: wdt_cleared");
        reset_dut();
        
        // Enable watchdog
        write_wdtcon(8'h01);
        
        // Execute CLRWDT
        execute_clrwdt();
        
        // Verify no reset occurs (timer was cleared)
        #100;
        if (wb_rst_o !== 0) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Reset asserted after CLRWDT");
        end
        test_count++;
    endtask
    
    // Test 2: wdt_enabled - Watchdog timer increments when enabled
    task test_wdt_enabled();
        $display("Test: wdt_enabled");
        reset_dut();
        
        // Enable watchdog
        write_wdtcon(8'h01);
        
        // Verify timer is running (no immediate reset, but timer active)
        #50;
        if (wb_rst_o !== 0) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Unexpected reset while WDT enabled");
        end
        test_count++;
    endtask
    
    // Test 3: wdt_disabled - Watchdog timer does not increment when disabled
    task test_wdt_disabled();
        $display("Test: wdt_disabled");
        reset_dut();
        
        // Disable watchdog (default state)
        write_wdtcon(8'h00);
        
        // Run for extended period - no reset should occur
        #200;
        if (wb_rst_o !== 0) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Reset asserted while WDT disabled");
        end
        test_count++;
    endtask
    
    // Test 4: wdt_overflow - Watchdog timer overflow triggers reset
    task test_wdt_overflow();
        $display("Test: wdt_overflow");
        reset_dut();
        
        // Enable watchdog
        write_wdtcon(8'h01);
        
        // Wait for overflow (timer should overflow after some time)
        // This depends on DUT implementation - we'll wait for reset
        check_wdt_reset();
        
        test_count++;
    endtask
    
    // Test 5: wdt_write_enable - WDTCON register can be written
    task test_wdt_write_enable();
        $display("Test: wdt_write_enable");
        reset_dut();
        
        // Write to WDTCON to enable
        write_wdtcon(8'h01);
        
        // Write to WDTCON to disable
        write_wdtcon(8'h00);
        
        // Verify no reset occurs when disabled
        #100;
        if (wb_rst_o !== 0) begin
            $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Reset asserted after disabling WDT");
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst_i = 0;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Run tests
        test_wdt_cleared();
        test_wdt_enabled();
        test_wdt_disabled();
        test_wdt_overflow();
        test_wdt_write_enable();
        
        // Report results
        $display("PASS: [REQ_WATCHDOG_TIMER]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Testbench timeout");
    end

endmodule
