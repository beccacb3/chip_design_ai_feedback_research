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
    
    // Task to check reset state
    task check_reset_state;
        input string check_name;
        begin
            // Sample after clock edge with small delay to avoid races
            @(posedge clk_i);
            #1;
            
            // Check reset output is asserted
            if (wb_rst_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - wb_rst_o not asserted", check_name);
            end
            
            // Check bus outputs are in reset state
            if (iwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - iwb_stb_o not deasserted", check_name);
            end
            if (dwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - dwb_stb_o not deasserted", check_name);
            end
            if (iwb_we_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - iwb_we_o not deasserted", check_name);
            end
            if (dwb_we_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - dwb_we_o not deasserted", check_name);
            end
            if (iwb_sel_o !== 2'b00) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - iwb_sel_o not reset", check_name);
            end
            if (iwb_adr_o !== {ISIZ{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - iwb_adr_o not reset to 0", check_name);
            end
            if (dwb_adr_o !== {DSIZ{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] %s - dwb_adr_o not reset to 0", check_name);
            end
        end
    endtask
    
    // Task to check post-reset state
    task check_post_reset;
        begin
            // Wait for reset release and allow core to start fetching
            repeat (3) @(posedge clk_i);
            #1;
            
            // Check reset output is deasserted
            if (wb_rst_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after reset release");
            end
            
            // Check instruction fetch begins
            if (iwb_stb_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET] instruction fetch not started after reset release");
            end
            
            // Check program counter starts at 0
            if (iwb_adr_o !== {ISIZ{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_RESET] program counter not starting at 0 after reset");
            end
            
            // Check data bus is idle
            if (dwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] data bus not idle after reset release");
            end
            
            // Check write enables remain deasserted
            if (iwb_we_o !== 1'b0 || dwb_we_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] write enables not deasserted after reset release");
            end
        end
    endtask
    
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
        
        // Test 1: reset_asserted - Check on first clock edge after reset
        rst_i = 1;
        @(posedge clk_i);
        #1;
        check_reset_state("reset_asserted");
        
        // Test 2: internal_reset_asserted - Hold reset for multiple cycles
        repeat (5) @(posedge clk_i);
        #1;
        check_reset_state("internal_reset_asserted");
        
        // Test 3: reset_released
        rst_i = 0;
        check_post_reset();
        
        // Test reset re-assertion
        rst_i = 1;
        @(posedge clk_i);
        #1;
        check_reset_state("second_reset_asserted");
        
        // Release reset again
        rst_i = 0;
        check_post_reset();
        
        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Monitor for unexpected bus activity during reset
    always @(posedge clk_i) begin
        if (rst_i) begin
            // Wait one more clock edge to ensure DUT has settled into reset state
            @(posedge clk_i);
            #1;
            if (iwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o asserted during reset");
            end
            if (dwb_stb_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] dwb_stb_o asserted during reset");
            end
        end
    end
    
endmodule
