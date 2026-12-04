`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    
    // Testbench control
    int error_count = 0;
    
    // Task to wait for wb_rst_o to become asserted
    task wait_for_reset_asserted();
        int wait_count = 0;
        begin
            // Poll for up to 20 clock cycles
            while (wb_rst_o !== 1'b1 && wait_count < 20) begin
                @(posedge clk_i);
                #1;
                wait_count++;
            end
            if (wb_rst_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted within 20 cycles of reset");
            end
        end
    endtask
    
    // Task to wait for wb_rst_o to become deasserted
    task wait_for_reset_deasserted();
        int wait_count = 0;
        begin
            // Poll for up to 20 clock cycles
            while (wb_rst_o !== 1'b0 && wait_count < 20) begin
                @(posedge clk_i);
                #1;
                wait_count++;
            end
            if (wb_rst_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted within 20 cycles of reset release");
            end
        end
    endtask
    
    // Task to check reset state
    task check_reset_state();
        begin
            // Check wb_rst_o is high during reset
            if (wb_rst_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during reset");
            end
            
            // Check instruction fetch pipeline is idle
            if (iwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o not deasserted during reset");
            end
            if (iwb_we_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_we_o not deasserted during reset");
            end
            if (iwb_adr_o !== {ISIZ{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_adr_o not zero during reset");
            end
            
            // Check data bus control is idle
            if (dwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] dwb_stb_o not deasserted during reset");
            end
            if (dwb_we_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] dwb_we_o not deasserted during reset");
            end
            if (dwb_adr_o !== {DSIZ{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] dwb_adr_o not zero during reset");
            end
        end
    endtask
    
    // Task to check normal operation state
    task check_normal_state();
        begin
            // Check wb_rst_o is low during normal operation
            if (wb_rst_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] wb_rst_o asserted during normal operation");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst_i = 1'b1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Wait for clock stabilization
        @(posedge clk_i);
        #1;
        
        // Scenario: reset_asserted
        $display("Testing reset_asserted...");
        // Wait for reset to propagate through DUT
        wait_for_reset_asserted();
        check_reset_state();
        
        // Hold reset for multiple cycles
        repeat (10) @(posedge clk_i);
        #1;
        
        // Scenario: internal_reset_asserted
        $display("Testing internal_reset_asserted...");
        check_reset_state();
        
        // Release reset
        rst_i = 1'b0;
        @(posedge clk_i);
        #1;
        
        // Scenario: reset_released
        $display("Testing reset_released...");
        // Wait for reset to deassert
        wait_for_reset_deasserted();
        check_normal_state();
        
        // Check that instruction fetch begins (PC should be 0)
        // Wait a few cycles for FSM to start fetching
        repeat (5) @(posedge clk_i);
        #1;
        
        // Check that instruction fetch is active
        if (iwb_stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] instruction fetch not started after reset release");
        end
        
        // Check PC starts at 0
        if (iwb_adr_o !== {ISIZ{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_RESET] PC not reset to 0 after reset release");
        end
        
        // Check data bus is idle (no data access during fetch)
        if (dwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] data bus active during instruction fetch");
        end
        
        // Additional checks for internal state reset
        // Verify that after reset, the core can execute a simple instruction
        // Provide a NOP instruction (0x0000) and check fetch behavior
        iwb_dat_i = 16'h0000; // NOP
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        #1;
        iwb_ack_i = 1'b0;
        
        // Check that the core advances to next fetch
        repeat (2) @(posedge clk_i);
        #1;
        
        // Verify PC incremented
        if (iwb_adr_o !== 20'h00001) begin
            $fatal(1, "FAIL: [REQ_RESET] PC did not increment after NOP execution");
        end
        
        // Verify wb_rst_o remains low during normal operation
        check_normal_state();
        
        // Test reset re-assertion
        rst_i = 1'b1;
        // Wait for reset to propagate
        wait_for_reset_asserted();
        
        // Check reset re-asserted
        check_reset_state();
        
        // Check PC reset to 0
        if (iwb_adr_o !== {ISIZ{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_RESET] PC not reset to 0 on reset re-assertion");
        end
        
        // Release reset again
        rst_i = 1'b0;
        // Wait for reset to deassert
        wait_for_reset_deasserted();
        
        // Verify normal operation resumes
        check_normal_state();
        
        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_RESET] Simulation timeout");
    end
    
endmodule
