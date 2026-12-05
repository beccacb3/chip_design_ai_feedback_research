`timescale 1ns/1ps

module tb_REQ_ACKNOWLEDGMENT_GENERATION;

// DUT signals
logic i_clk;
logic i_req;
logic i_write;
logic [127:0] i_wdata;
logic [15:0] i_be;
logic [31:0] i_addr;
logic [127:0] o_rdata;
logic o_ack;
logic o_valid;
logic i_accepted;
logic o_write;
logic [127:0] o_wdata;
logic [15:0] o_be;
logic [31:0] o_addr;
logic [127:0] i_rdata;
logic i_rdata_valid;

// Clock generation
initial begin
    i_clk = 0;
    forever #5 i_clk = ~i_clk;
end

// DUT instantiation
a25_wishbone_buf dut (
    .i_clk(i_clk),
    .i_req(i_req),
    .i_write(i_write),
    .i_wdata(i_wdata),
    .i_be(i_be),
    .i_addr(i_addr),
    .o_rdata(o_rdata),
    .o_ack(o_ack),
    .o_valid(o_valid),
    .i_accepted(i_accepted),
    .o_write(o_write),
    .o_wdata(o_wdata),
    .o_be(o_be),
    .o_addr(o_addr),
    .i_rdata(i_rdata),
    .i_rdata_valid(i_rdata_valid)
);

// Testbench variables
int test_count;

// Task to reset DUT state
task reset_dut();
    begin
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
    end
endtask

// Task to apply a write request
task apply_write(input [127:0] wdata, input [15:0] be, input [31:0] addr);
    begin
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 1;
        i_wdata = wdata;
        i_be = be;
        i_addr = addr;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
    end
endtask

// Task to apply a read request
task apply_read(input [31:0] addr);
    begin
        @(posedge i_clk);
        #1;
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        i_accepted = 0;
        i_rdata_valid = 0;
        @(posedge i_clk);
        #1;
        i_req = 0;
        i_write = 0;
    end
endtask

// Task to simulate bus acceptance
task bus_accept();
    begin
        @(posedge i_clk);
        #1;
        i_accepted = 1;
        @(posedge i_clk);
        #1;
        i_accepted = 0;
    end
endtask

// Task to provide read data
task provide_read_data(input [127:0] rdata);
    begin
        @(posedge i_clk);
        #1;
        i_rdata = rdata;
        i_rdata_valid = 1;
        @(posedge i_clk);
        #1;
        i_rdata_valid = 0;
    end
endtask

// Test 1: ack_direct_write - Write accepted directly when buffer empty
task test_ack_direct_write();
    begin
        $display("Testing ack_direct_write...");
        reset_dut();
        
        // Apply write request
        apply_write(128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344, 16'hFFFF, 32'h0000_1000);
        
        // Simulate bus acceptance
        bus_accept();
        
        // Wait for DUT to process the acceptance
        @(posedge i_clk);
        #1;
        
        // Check that o_ack is asserted (direct acceptance)
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not asserted for direct write");
        end
        
        // Check outputs match request
        if (o_wdata !== 128'hDEAD_BEEF_1234_5678_9ABC_DEF0_1122_3344) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_wdata mismatch");
        end
        if (o_addr !== 32'h0000_1000) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_addr mismatch");
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_be mismatch");
        end
        if (o_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_write mismatch");
        end
        
        // Wait for ack to deassert
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_direct_write: o_ack not deasserted after cycle");
        end
        
        $display("PASS: ack_direct_write");
    end
endtask

// Test 2: ack_read_data_valid - Read data valid generates ack
task test_ack_read_data_valid();
    begin
        $display("Testing ack_read_data_valid...");
        reset_dut();
        
        // Apply read request
        apply_read(32'h0000_2000);
        
        // Wait for DUT to process the request
        @(posedge i_clk);
        #1;
        
        // Check that o_ack is not asserted yet
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack asserted before data valid");
        end
        
        // Simulate bus acceptance
        bus_accept();
        
        // Provide read data
        provide_read_data(128'hA5A5_A5A5_5A5A_5A5A_1234_5678_9ABC_DEF0);
        
        // Wait for DUT to process read data
        @(posedge i_clk);
        #1;
        
        // Check that o_ack is asserted
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not asserted when read data valid");
        end
        
        // Check o_rdata
        if (o_rdata !== 128'hA5A5_A5A5_5A5A_5A5A_1234_5678_9ABC_DEF0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_rdata mismatch");
        end
        
        // Wait for ack to deassert
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_read_data_valid: o_ack not deasserted after cycle");
        end
        
        $display("PASS: ack_read_data_valid");
    end
endtask

// Test 3: ack_owed_pop - Acknowledgment owed when buffer full, satisfied by pop
task test_ack_owed_pop();
    begin
        $display("Testing ack_owed_pop...");
        reset_dut();
        
        // Fill buffer with two writes
        apply_write(128'h1111_1111_2222_2222_3333_3333_4444_4444, 16'h00FF, 32'h0000_3000);
        bus_accept();
        @(posedge i_clk);
        #1;
        
        apply_write(128'h5555_5555_6666_6666_7777_7777_8888_8888, 16'hFF00, 32'h0000_4000);
        bus_accept();
        @(posedge i_clk);
        #1;
        
        // Third write should be buffered but not acknowledged immediately
        apply_write(128'h9999_9999_AAAA_AAAA_BBBB_BBBB_CCCC_CCCC, 16'h0F0F, 32'h0000_5000);
        
        // Wait for DUT to process the third write
        @(posedge i_clk);
        #1;
        
        // Check that o_ack is not asserted (buffer full, ack owed)
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack asserted when buffer full");
        end
        
        // Now pop one entry by accepting the first write
        bus_accept();
        
        // Wait for DUT to process the pop
        @(posedge i_clk);
        #1;
        
        // Check that o_ack is asserted (owed ack satisfied by pop)
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not asserted when owed ack satisfied");
        end
        
        // Wait for ack to deassert
        @(posedge i_clk);
        #1;
        if (o_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] ack_owed_pop: o_ack not deasserted after cycle");
        end
        
        $display("PASS: ack_owed_pop");
    end
endtask

// Main test sequence
initial begin
    test_count = 0;
    
    // Run all tests
    test_ack_direct_write();
    test_count++;
    
    test_ack_read_data_valid();
    test_count++;
    
    test_ack_owed_pop();
    test_count++;
    
    // All tests passed
    $display("PASS: [REQ_ACKNOWLEDGMENT_GENERATION]");
    $finish;
end

// Timeout watchdog
initial begin
    #1000;
    $fatal(1, "FAIL: [REQ_ACKNOWLEDGMENT_GENERATION] Testbench timeout");
end

endmodule
