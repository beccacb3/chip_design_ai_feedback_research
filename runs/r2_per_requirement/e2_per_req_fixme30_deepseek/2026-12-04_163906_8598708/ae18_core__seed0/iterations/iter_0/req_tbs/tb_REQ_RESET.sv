`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    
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
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Test control
    initial begin
        // Initialize inputs
        rst_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        
        // Wait for initial stabilization
        @(posedge clk_i);
        #1;
        
        // Test 1: reset_asserted - Check reset output is asserted
        rst_i = 1;
        @(posedge clk_i);
        #1;
        if (wb_rst_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during reset");
        end
        
        // Test 2: internal_reset_asserted - Check internal state is reset
        // Check instruction fetch pipeline signals
        if (iwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o not deasserted during reset");
        end
        if (iwb_we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_we_o not deasserted during reset");
        end
        if (iwb_adr_o !== {ISIZ{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_adr_o not zero during reset");
        end
        if (iwb_dat_o !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_dat_o not zero during reset");
        end
        if (iwb_sel_o !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_sel_o not zero during reset");
        end
        
        // Check data bus control signals
        if (dwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] dwb_stb_o not deasserted during reset");
        end
        if (dwb_we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] dwb_we_o not deasserted during reset");
        end
        if (dwb_adr_o !== {DSIZ{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_RESET] dwb_adr_o not zero during reset");
        end
        if (dwb_dat_o !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_RESET] dwb_dat_o not zero during reset");
        end
        
        // Test 3: reset_released - Check reset output deasserts and core starts
        rst_i = 0;
        @(posedge clk_i);
        #1;
        if (wb_rst_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after reset release");
        end
        
        // After reset release, core should start fetching from reset vector
        // Check that instruction fetch begins (strobe should eventually assert)
        // Wait a few cycles for FSM to transition
        repeat (5) @(posedge clk_i);
        #1;
        
        // Verify core is operational by checking it attempts instruction fetch
        // The core should assert iwb_stb_o when fetching
        if (iwb_stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Core not fetching instructions after reset release");
        end
        
        // Check program counter reset value (should be 0x00000)
        if (iwb_adr_o !== {ISIZ{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_RESET] Program counter not reset to 0x00000");
        end
        
        // Test reset re-assertion
        rst_i = 1;
        @(posedge clk_i);
        #1;
        if (wb_rst_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not re-asserted on second reset");
        end
        
        // Check that fetch stops during reset
        if (iwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o not deasserted during second reset");
        end
        
        // Release reset again
        rst_i = 0;
        @(posedge clk_i);
        #1;
        if (wb_rst_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after second reset release");
        end
        
        // Verify core resumes fetching
        repeat (5) @(posedge clk_i);
        #1;
        if (iwb_stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Core not fetching after second reset release");
        end
        
        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk_i) begin
        // Add any additional monitoring if needed
    end
    
endmodule
