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
    
    // Internal state tracking
    logic [1:0] expected_quarter;
    logic [3:0] expected_fsm;
    logic [15:0] expected_pc;
    logic [15:0] expected_iwb_adr;
    logic [7:0] expected_dwb_adr;
    logic expected_iwb_stb, expected_dwb_stb;
    logic expected_iwb_we, expected_dwb_we;
    
    // Test control
    integer test_count;
    integer errors;
    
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
    
    // Task to check quarter advancement
    task check_quarter_advance;
        input [1:0] expected_q;
        input string scenario;
        begin
            // Sample after clock edge
            @(posedge clk_i);
            #1;
            if (dut.rFSM != 4'h0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] %s: FSM not in RUN state, got %0h", scenario, dut.rFSM);
            end
            if (dut.rNXT != expected_q) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] %s: Quarter not advanced to %0d, got %0d", scenario, expected_q, dut.rNXT);
            end
        end
    endtask
    
    // Task to check quarter stall
    task check_quarter_stall;
        input [1:0] expected_q;
        input string scenario;
        begin
            @(posedge clk_i);
            #1;
            if (dut.rNXT != expected_q) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] %s: Quarter should be stalled at %0d, got %0d", scenario, expected_q, dut.rNXT);
            end
        end
    endtask
    
    // Task to check sleep mode
    task check_sleep_mode;
        input string scenario;
        begin
            @(posedge clk_i);
            #1;
            if (dut.rFSM != 4'h3) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] %s: FSM not in SLEEP state, got %0h", scenario, dut.rFSM);
            end
            if (dut.rNXT != 2'h0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] %s: Quarter should be 0 in sleep, got %0d", scenario, dut.rNXT);
            end
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            int_i = 2'b00;
            inte_i = 2'b00;
            @(posedge clk_i);
            #1;
            rst_i = 0;
            @(posedge clk_i);
            #1;
        end
    endtask
    
    // Task to provide instruction fetch
    task fetch_instruction;
        input [15:0] instruction;
        begin
            iwb_dat_i = instruction;
            iwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            iwb_ack_i = 0;
        end
    endtask
    
    // Task to provide data memory response
    task data_mem_response;
        input [7:0] data;
        begin
            dwb_dat_i = data;
            dwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            dwb_ack_i = 0;
        end
    endtask
    
    // Test: quarter_advance_enabled
    task test_quarter_advance_enabled;
        begin
            $display("Testing quarter_advance_enabled...");
            reset_dut();
            
            // Provide NOP instruction (0x0000)
            fetch_instruction(16'h0000);
            
            // Check Q0 -> Q1 advancement
            check_quarter_advance(2'h1, "quarter_advance_enabled");
            
            // Check Q1 -> Q2
            check_quarter_advance(2'h2, "quarter_advance_enabled");
            
            // Check Q2 -> Q3
            check_quarter_advance(2'h3, "quarter_advance_enabled");
            
            // Check Q3 -> Q0
            check_quarter_advance(2'h0, "quarter_advance_enabled");
            
            $display("  quarter_advance_enabled: PASS");
        end
    endtask
    
    // Test: quarter_bus_stall
    task test_quarter_bus_stall;
        begin
            $display("Testing quarter_bus_stall...");
            reset_dut();
            
            // Start instruction fetch but stall with no ack
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            @(posedge clk_i);
            #1;
            
            // Quarter should not advance while waiting for ack
            check_quarter_stall(2'h0, "quarter_bus_stall");
            
            // Provide ack and check advancement
            iwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            iwb_ack_i = 0;
            
            check_quarter_advance(2'h1, "quarter_bus_stall");
            
            $display("  quarter_bus_stall: PASS");
        end
    endtask
    
    // Test: quarter_sleep_stall
    task test_quarter_sleep_stall;
        begin
            $display("Testing quarter_sleep_stall...");
            reset_dut();
            
            // Execute SLEEP instruction (0x0003)
            fetch_instruction(16'h0003);
            
            // Check that FSM enters sleep and quarter stays at 0
            check_sleep_mode("quarter_sleep_stall");
            
            // Verify quarter doesn't advance in sleep
            @(posedge clk_i);
            #1;
            if (dut.rNXT != 2'h0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_sleep_stall: Quarter advanced in sleep mode");
            end
            
            $display("  quarter_sleep_stall: PASS");
        end
    endtask
    
    // Test: quarter_q0
    task test_quarter_q0;
        begin
            $display("Testing quarter_q0...");
            reset_dut();
            
            // After reset, should be in Q0
            if (dut.rNXT != 2'h0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] quarter_q0: Not in Q0 after reset, got %0d", dut.rNXT);
            end
            
            // Check Q0 behavior - instruction fetch phase
            fetch_instruction(16'h0000);
            
            // Should be in Q1 after fetch
            check_quarter_advance(2'h1, "quarter_q0");
            
            $display("  quarter_q0: PASS");
        end
    endtask
    
    // Test: quarter_q1
    task test_quarter_q1;
        begin
            $display("Testing quarter_q1...");
            reset_dut();
            
            // Get to Q1
            fetch_instruction(16'h0000);
            check_quarter_advance(2'h1, "quarter_q1");
            
            // Check Q1 behavior - decode phase
            // Should advance to Q2
            check_quarter_advance(2'h2, "quarter_q1");
            
            $display("  quarter_q1: PASS");
        end
    endtask
    
    // Test: quarter_q2
    task test_quarter_q2;
        begin
            $display("Testing quarter_q2...");
            reset_dut();
            
            // Get to Q2
            fetch_instruction(16'h0000);
            check_quarter_advance(2'h1, "quarter_q2");
            check_quarter_advance(2'h2, "quarter_q2");
            
            // Check Q2 behavior - execute phase
            // Should advance to Q3
            check_quarter_advance(2'h3, "quarter_q2");
            
            $display("  quarter_q2: PASS");
        end
    endtask
    
    // Test: quarter_q3
    task test_quarter_q3;
        begin
            $display("Testing quarter_q3...");
            reset_dut();
            
            // Get to Q3
            fetch_instruction(16'h0000);
            check_quarter_advance(2'h1, "quarter_q3");
            check_quarter_advance(2'h2, "quarter_q3");
            check_quarter_advance(2'h3, "quarter_q3");
            
            // Check Q3 behavior - writeback phase
            // Should advance to Q0
            check_quarter_advance(2'h0, "quarter_q3");
            
            $display("  quarter_q3: PASS");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        errors = 0;
        
        // Run all tests
        test_quarter_advance_enabled();
        test_count++;
        
        test_quarter_bus_stall();
        test_count++;
        
        test_quarter_sleep_stall();
        test_count++;
        
        test_quarter_q0();
        test_count++;
        
        test_quarter_q1();
        test_count++;
        
        test_quarter_q2();
        test_count++;
        
        test_quarter_q3();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_QUARTERS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_CLOCK_QUARTERS] Testbench timeout");
    end

endmodule
