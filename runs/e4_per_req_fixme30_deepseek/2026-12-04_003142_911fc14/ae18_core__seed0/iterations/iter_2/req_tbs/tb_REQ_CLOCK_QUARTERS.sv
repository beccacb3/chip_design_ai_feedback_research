`timescale 1ns/1ps

module tb_REQ_CLOCK_QUARTERS;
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
    
    // Test control
    integer test_count;
    
    // Helper task to reset DUT
    task reset_dut();
        begin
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
        end
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input int cycles);
        begin
            repeat(cycles) @(posedge clk_i);
        end
    endtask
    
    // Task to check quarter advance enabled scenario
    task check_quarter_advance_enabled();
        logic [ISIZ-1:0] addr_before;
        logic [ISIZ-1:0] addr_after;
        begin
            // Reset DUT
            reset_dut();
            
            // Provide a NOP instruction and acknowledge
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1;
            
            // Wait for instruction fetch to complete
            wait_cycles(2);
            
            // Check that instruction fetch strobe is active
            if (iwb_stb_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_advance_enabled: iwb_stb_o not asserted during fetch");
            end
            
            // Record address
            addr_before = iwb_adr_o;
            
            // Wait several cycles and check address advances (quarters advancing)
            wait_cycles(4);
            addr_after = iwb_adr_o;
            
            // Verify address advanced (core is running through quarters)
            if (addr_after === addr_before) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_advance_enabled: address did not advance, quarters not progressing");
            end
            
            $display("INFO: [REQ_CLOCK_QUARTERS] quarter_advance_enabled check passed");
        end
    endtask
    
    // Task to check quarter bus stall scenario
    task check_quarter_bus_stall();
        logic [ISIZ-1:0] addr_before_stall;
        logic [ISIZ-1:0] addr_after_stall;
        begin
            // Reset DUT
            reset_dut();
            
            // Provide instruction but no acknowledge (stall)
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            
            // Wait for fetch attempt
            wait_cycles(2);
            
            // Check strobe is asserted
            if (iwb_stb_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_bus_stall: iwb_stb_o not asserted during stalled fetch");
            end
            
            // Record address before stall
            addr_before_stall = iwb_adr_o;
            
            // Wait several cycles with no acknowledge
            wait_cycles(4);
            
            // Check address hasn't changed (stalled - quarters not advancing)
            addr_after_stall = iwb_adr_o;
            if (addr_after_stall !== addr_before_stall) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_bus_stall: address changed during stall, quarters advanced incorrectly");
            end
            
            // Now provide acknowledge
            iwb_ack_i = 1;
            wait_cycles(2);
            
            // Check that address advances after acknowledge
            addr_after_stall = iwb_adr_o;
            if (addr_after_stall === addr_before_stall) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_bus_stall: address did not advance after acknowledge");
            end
            
            $display("INFO: [REQ_CLOCK_QUARTERS] quarter_bus_stall check passed");
        end
    endtask
    
    // Task to check quarter sleep stall scenario
    task check_quarter_sleep_stall();
        logic [ISIZ-1:0] sleep_addr;
        logic [ISIZ-1:0] check_addr;
        begin
            // Reset DUT
            reset_dut();
            
            // Execute SLEEP instruction (0x0003 in this architecture)
            // First fetch the sleep instruction
            iwb_dat_i = 16'h0003;  // SLEEP opcode
            iwb_ack_i = 1;
            wait_cycles(2);
            
            // Now check that core enters sleep mode
            // In sleep mode, instruction fetch should stop
            iwb_ack_i = 0;
            wait_cycles(4);
            
            // Check that strobe is deasserted (sleep mode - quarters stalled)
            if (iwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_sleep_stall: iwb_stb_o still asserted in sleep mode");
            end
            
            // Check that address doesn't change (quarters not advancing)
            sleep_addr = iwb_adr_o;
            wait_cycles(4);
            check_addr = iwb_adr_o;
            if (check_addr !== sleep_addr) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_sleep_stall: address changed during sleep, quarters advanced");
            end
            
            // Wake up with interrupt
            int_i = 2'b01;
            inte_i = 2'b11;
            wait_cycles(2);
            
            // Check that core resumes fetching (quarters resume)
            if (iwb_stb_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_sleep_stall: core did not wake from sleep");
            end
            
            $display("INFO: [REQ_CLOCK_QUARTERS] quarter_sleep_stall check passed");
        end
    endtask
    
    // Task to check quarter Q0 scenario
    task check_quarter_q0();
        logic [ISIZ-1:0] addr_check;
        begin
            // Reset DUT
            reset_dut();
            
            // Provide NOP instruction
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1;
            
            // Sample at first clock edge after reset
            @(posedge clk_i);
            #1;
            
            // In Q0, instruction fetch should be initiated
            if (iwb_stb_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q0: fetch strobe not asserted in Q0");
            end
            
            // Check address is valid (not unknown)
            addr_check = iwb_adr_o;
            if (addr_check === {ISIZ{1'bx}}) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q0: address is unknown in Q0");
            end
            
            $display("INFO: [REQ_CLOCK_QUARTERS] quarter_q0 check passed");
        end
    endtask
    
    // Task to check quarter Q1 scenario
    task check_quarter_q1();
        logic [ISIZ-1:0] addr_q0;
        logic [ISIZ-1:0] addr_q1;
        begin
            // Reset DUT
            reset_dut();
            
            // Provide NOP instruction
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1;
            
            // Sample at Q0
            @(posedge clk_i);
            #1;
            addr_q0 = iwb_adr_o;
            
            // Wait for Q1 (next clock edge)
            @(posedge clk_i);
            #1;
            addr_q1 = iwb_adr_o;
            
            // In Q1, instruction should be latched/decoded
            // Check that fetch strobe remains active
            if (iwb_stb_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q1: fetch strobe not asserted in Q1");
            end
            
            // Check address is stable (same as Q0 for same instruction fetch)
            if (addr_q1 !== addr_q0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q1: address changed between Q0 and Q1");
            end
            
            $display("INFO: [REQ_CLOCK_QUARTERS] quarter_q1 check passed");
        end
    endtask
    
    // Task to check quarter Q2 scenario
    task check_quarter_q2();
        logic [ISIZ-1:0] addr_q1;
        logic [ISIZ-1:0] addr_q2;
        begin
            // Reset DUT
            reset_dut();
            
            // Provide NOP instruction
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1;
            
            // Wait for Q1
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            addr_q1 = iwb_adr_o;
            
            // Wait for Q2
            @(posedge clk_i);
            #1;
            addr_q2 = iwb_adr_o;
            
            // In Q2, execution should occur
            // Check that fetch strobe is still active for next fetch
            if (iwb_stb_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q2: fetch strobe not asserted in Q2");
            end
            
            // Check address is stable during execution phase
            if (addr_q2 !== addr_q1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q2: address changed during execution phase");
            end
            
            $display("INFO: [REQ_CLOCK_QUARTERS] quarter_q2 check passed");
        end
    endtask
    
    // Task to check quarter Q3 scenario
    task check_quarter_q3();
        logic [ISIZ-1:0] addr_q2;
        logic [ISIZ-1:0] addr_q3;
        begin
            // Reset DUT
            reset_dut();
            
            // Provide NOP instruction
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1;
            
            // Wait for Q2
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            @(posedge clk_i);
            #1;
            addr_q2 = iwb_adr_o;
            
            // Wait for Q3
            @(posedge clk_i);
            #1;
            addr_q3 = iwb_adr_o;
            
            // In Q3, write-back should occur
            // Check that fetch strobe is still active
            if (iwb_stb_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q3: fetch strobe not asserted in Q3");
            end
            
            // Check address is stable during write-back phase
            if (addr_q3 !== addr_q2) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q3: address changed during write-back phase");
            end
            
            $display("INFO: [REQ_CLOCK_QUARTERS] quarter_q3 check passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        $display("INFO: [REQ_CLOCK_QUARTERS] Starting tests");
        
        // Run all quarter tests
        check_quarter_advance_enabled();
        test_count++;
        
        check_quarter_bus_stall();
        test_count++;
        
        check_quarter_sleep_stall();
        test_count++;
        
        check_quarter_q0();
        test_count++;
        
        check_quarter_q1();
        test_count++;
        
        check_quarter_q2();
        test_count++;
        
        check_quarter_q3();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_QUARTERS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Test timeout");
    end
    
endmodule
