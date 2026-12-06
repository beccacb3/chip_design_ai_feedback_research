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
    
    // Internal observation signals (via hierarchical reference)
    logic [1:0] rFSM_q;
    logic [1:0] rNXT_q;
    logic [1:0] rQ_q;
    logic rSLEEP_q;
    
    // Testbench control
    integer test_num = 0;
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:4095];
    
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
    
    // Hierarchical references to internal signals
    assign rFSM_q = dut.rFSM;
    assign rNXT_q = dut.rNXT;
    assign rQ_q = dut.rQ;
    assign rSLEEP_q = dut.rSLEEP;
    
    // Clock generation
    initial begin
        clk_i = 0;
        forever #5 clk_i = ~clk_i;
    end
    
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
    
    // Task: Wait for specific quarter
    task wait_for_quarter(input [1:0] q);
        integer timeout;
        timeout = 0;
        while (rQ_q !== q) begin
            @(posedge clk_i);
            timeout++;
            if (timeout > 100) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Timeout waiting for quarter %0d", q);
            end
        end
    endtask
    
    // Task: Check quarter sequence
    task check_quarter_sequence();
        logic [1:0] expected_q;
        integer i;
        expected_q = 2'h0;
        // Check initial quarter after reset
        @(negedge clk_i);
        if (rQ_q !== 2'h0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Initial quarter not Q0 after reset, got %0d", rQ_q);
        end
        // Check sequence Q0->Q1->Q2->Q3->Q0
        for (i = 0; i < 8; i++) begin
            @(posedge clk_i);
            @(negedge clk_i);
            expected_q = (expected_q + 1) & 2'h3;
            if (rQ_q !== expected_q) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter sequence mismatch, expected %0d got %0d", expected_q, rQ_q);
            end
        end
    endtask
    
    // Task: Test quarter advance enabled
    task test_quarter_advance_enabled();
        test_num++;
        $display("Test %0d: quarter_advance_enabled", test_num);
        reset_dut();
        // Ensure not in sleep mode
        if (rSLEEP_q) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] DUT in sleep mode after reset");
        end
        // Check quarter advances with bus synchronized
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        check_quarter_sequence();
    endtask
    
    // Task: Test quarter bus stall
    task test_quarter_bus_stall();
        logic [1:0] q_before;
        test_num++;
        $display("Test %0d: quarter_bus_stall", test_num);
        reset_dut();
        // Stall instruction bus
        iwb_ack_i = 0;
        dwb_ack_i = 1;
        @(negedge clk_i);
        q_before = rQ_q;
        // Wait a few cycles, quarter should not advance
        repeat (4) @(posedge clk_i);
        @(negedge clk_i);
        if (rQ_q !== q_before) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter advanced during instruction bus stall");
        end
        // Stall data bus
        iwb_ack_i = 1;
        dwb_ack_i = 0;
        @(negedge clk_i);
        q_before = rQ_q;
        repeat (4) @(posedge clk_i);
        @(negedge clk_i);
        if (rQ_q !== q_before) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter advanced during data bus stall");
        end
        // Release stalls, quarter should advance
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        check_quarter_sequence();
    endtask
    
    // Task: Test quarter sleep stall
    task test_quarter_sleep_stall();
        logic [1:0] q_before;
        test_num++;
        $display("Test %0d: quarter_sleep_stall", test_num);
        reset_dut();
        // Force sleep mode via hierarchical reference
        dut.rSLEEP = 1;
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        @(negedge clk_i);
        q_before = rQ_q;
        // Wait a few cycles, quarter should not advance in sleep
        repeat (4) @(posedge clk_i);
        @(negedge clk_i);
        if (rQ_q !== q_before) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Quarter advanced during sleep mode");
        end
        // Wake up
        dut.rSLEEP = 0;
        check_quarter_sequence();
    endtask
    
    // Task: Test individual quarters
    task test_quarter_q0();
        test_num++;
        $display("Test %0d: quarter_q0", test_num);
        reset_dut();
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        wait_for_quarter(2'h0);
        // Check Q0 specific behavior - instruction fetch phase
        if (dut.rIWBSTB !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q0: Instruction bus strobe not asserted");
        end
    endtask
    
    task test_quarter_q1();
        test_num++;
        $display("Test %0d: quarter_q1", test_num);
        reset_dut();
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        wait_for_quarter(2'h1);
        // Check Q1 specific behavior - decode phase
        // Instruction data should be latched
        if (dut.rIR === 16'h0000) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q1: Instruction register not loaded");
        end
    endtask
    
    task test_quarter_q2();
        test_num++;
        $display("Test %0d: quarter_q2", test_num);
        reset_dut();
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        wait_for_quarter(2'h2);
        // Check Q2 specific behavior - execute phase
        // Data bus should be active for memory operations
        if (dut.rDWBSTB !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q2: Data bus strobe should be deasserted for non-memory instruction");
        end
    endtask
    
    task test_quarter_q3();
        test_num++;
        $display("Test %0d: quarter_q3", test_num);
        reset_dut();
        iwb_ack_i = 1;
        dwb_ack_i = 1;
        wait_for_quarter(2'h3);
        // Check Q3 specific behavior - writeback phase
        // Status flags should be updated
        if (dut.rSTATUS_ === 8'h00) begin
            $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Q3: Status register not updated");
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize signals
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Run tests
        test_quarter_advance_enabled();
        test_quarter_bus_stall();
        test_quarter_sleep_stall();
        test_quarter_q0();
        test_quarter_q1();
        test_quarter_q2();
        test_quarter_q3();
        
        $display("PASS: [REQ_CLOCK_QUARTERS]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Simulation timeout");
    end
    
endmodule
