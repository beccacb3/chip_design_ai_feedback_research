`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
    parameter dw = 8;
    
    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [dw:1] din;
    logic we;
    logic [dw:1] dout;
    logic re;
    logic full;
    logic empty;
    
    // Test variables
    logic [dw:1] expected_dout;
    logic expected_full;
    logic expected_empty;
    logic [1:0] expected_wp;
    logic [1:0] expected_rp;
    logic expected_gb;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // DUT instantiation
    fifo4 #(.dw(dw)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );
    
    // Task to check reset state
    task check_reset_state;
        input string scenario;
        begin
            // Check empty flag
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: empty not asserted after reset", scenario);
            end
            // Check full flag
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: full not deasserted after reset", scenario);
            end
            // Check dout (should be 0 after reset)
            if (dout !== {dw{1'b0}}) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: dout not zero after reset", scenario);
            end
        end
    endtask
    
    // Task to perform reset
    task do_reset;
        begin
            rst = 1'b0;
            @(negedge clk);
            @(posedge clk);
            #1;
            rst = 1'b1;
        end
    endtask
    
    // Task to write data
    task write_data;
        input [dw:1] data;
        begin
            @(negedge clk);
            din = data;
            we = 1'b1;
            @(posedge clk);
            #1;
            we = 1'b0;
            din = {dw{1'b0}};
        end
    endtask
    
    // Task to read data
    task read_data;
        begin
            @(negedge clk);
            re = 1'b1;
            @(posedge clk);
            #1;
            re = 1'b0;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        rst = 1'b1;
        clr = 1'b0;
        din = {dw{1'b0}};
        we = 1'b0;
        re = 1'b0;
        
        // Wait for initial stabilization
        #20;
        
        // Test 1: reset_asserted - Basic reset
        $display("Testing reset_asserted scenario...");
        // First fill some data to ensure reset works
        write_data(8'hA5);
        write_data(8'h5A);
        write_data(8'hFF);
        write_data(8'h00);
        
        // Check FIFO is full
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted: FIFO should be full before reset");
        end
        
        // Apply reset
        do_reset();
        
        // Check reset state
        check_reset_state("reset_asserted");
        
        // Verify FIFO can be used after reset
        write_data(8'h11);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted: FIFO should not be empty after write");
        end
        read_data();
        if (dout !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted: Read data mismatch after reset");
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted: FIFO should be empty after read");
        end
        
        // Test 2: reset_asserted_with_we - Reset while write enable is active
        $display("Testing reset_asserted_with_we scenario...");
        // Fill FIFO
        write_data(8'h22);
        write_data(8'h33);
        write_data(8'h44);
        write_data(8'h55);
        
        // Assert reset while we is high
        @(negedge clk);
        rst = 1'b0;
        we = 1'b1;
        din = 8'h66;
        @(posedge clk);
        #1;
        rst = 1'b1;
        we = 1'b0;
        din = {dw{1'b0}};
        
        // Check reset state
        check_reset_state("reset_asserted_with_we");
        
        // Verify no data was written during reset
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_we: FIFO should be empty after reset with we");
        end
        
        // Test 3: reset_asserted_with_re - Reset while read enable is active
        $display("Testing reset_asserted_with_re scenario...");
        // Fill FIFO
        write_data(8'h77);
        write_data(8'h88);
        write_data(8'h99);
        write_data(8'hAA);
        
        // Assert reset while re is high
        @(negedge clk);
        rst = 1'b0;
        re = 1'b1;
        @(posedge clk);
        #1;
        rst = 1'b1;
        re = 1'b0;
        
        // Check reset state
        check_reset_state("reset_asserted_with_re");
        
        // Verify FIFO is empty and can be used
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_re: FIFO should be empty after reset with re");
        end
        
        // Test 4: Multiple resets
        $display("Testing multiple resets scenario...");
        write_data(8'hBB);
        do_reset();
        check_reset_state("multiple_resets_1");
        
        write_data(8'hCC);
        write_data(8'hDD);
        do_reset();
        check_reset_state("multiple_resets_2");
        
        // Test 5: Reset after partial fill
        $display("Testing reset after partial fill scenario...");
        write_data(8'hEE);
        write_data(8'hFF);
        do_reset();
        check_reset_state("partial_fill_reset");
        
        // Test 6: Reset when FIFO is empty
        $display("Testing reset when empty scenario...");
        do_reset();
        check_reset_state("empty_reset");
        
        // Test 7: Reset with simultaneous we and re
        $display("Testing reset with simultaneous we and re scenario...");
        write_data(8'h12);
        write_data(8'h34);
        
        @(negedge clk);
        rst = 1'b0;
        we = 1'b1;
        re = 1'b1;
        din = 8'h56;
        @(posedge clk);
        #1;
        rst = 1'b1;
        we = 1'b0;
        re = 1'b0;
        din = {dw{1'b0}};
        
        check_reset_state("simultaneous_we_re_reset");
        
        // Test 8: Verify reset clears clr state
        $display("Testing reset with clr scenario...");
        clr = 1'b1;
        @(negedge clk);
        @(posedge clk);
        #1;
        clr = 1'b0;
        
        write_data(8'h67);
        do_reset();
        check_reset_state("reset_after_clr");
        
        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clk) begin
        if (rst === 1'b0) begin
            // During reset, all outputs should be in reset state
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] empty not asserted during reset");
            end
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] full not deasserted during reset");
            end
        end
    end
    
endmodule
