`timescale 1ns/1ps

module tb_REQ_BUSY_READING_STATE;
    // DUT signals
    logic i_clk = 0;
    logic i_req = 0;
    logic i_write = 0;
    logic [127:0] i_wdata = 0;
    logic [15:0] i_be = 0;
    logic [31:0] i_addr = 0;
    logic [127:0] o_rdata;
    logic o_ack;
    logic o_valid;
    logic i_accepted = 0;
    logic o_write;
    logic [127:0] o_wdata;
    logic [15:0] o_be;
    logic [31:0] o_addr;
    logic [127:0] i_rdata = 0;
    logic i_rdata_valid = 0;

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

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Test state tracking
    logic [127:0] expected_rdata;
    logic [31:0] test_addr;
    logic [127:0] test_wdata;
    logic [15:0] test_be;

    // Task to apply reset (initialize state)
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
            @(posedge i_clk);
            #1;
        end
    endtask

    // Task to issue a read request
    task issue_read(input [31:0] addr);
        begin
            @(posedge i_clk);
            #1;
            i_req = 1;
            i_write = 0;
            i_addr = addr;
            i_accepted = 1; // Accept immediately
            @(posedge i_clk);
            #1;
            i_req = 0;
            i_accepted = 0;
            // Wait for DUT to process the request
            @(posedge i_clk);
            #1;
            @(posedge i_clk);
            #1;
        end
    endtask

    // Task to provide read data
    task provide_read_data(input [127:0] data);
        begin
            @(posedge i_clk);
            #1;
            i_rdata = data;
            i_rdata_valid = 1;
            @(posedge i_clk);
            #1;
            i_rdata_valid = 0;
            i_rdata = 0;
            // Wait for DUT to process the data
            @(posedge i_clk);
            #1;
            @(posedge i_clk);
            #1;
        end
    endtask

    // Test 1: busy_reading_set - verify o_valid high and o_write low during read
    task test_busy_reading_set();
        begin
            $display("  [TEST] busy_reading_set");
            reset_dut();
            
            // Issue read request
            test_addr = 32'h0000_1000;
            issue_read(test_addr);
            
            // Check that o_valid is high and o_write is low (read transaction active)
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high during read transaction");
            end
            if (o_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_write not low during read transaction");
            end
            if (o_addr !== test_addr) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_addr mismatch during read transaction");
            end
            
            // Complete the read
            expected_rdata = 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF;
            provide_read_data(expected_rdata);
            
            // Check o_rdata
            if (o_rdata !== expected_rdata) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch after read completion");
            end
        end
    endtask

    // Test 2: busy_reading_clear - verify o_valid goes low after read data valid
    task test_busy_reading_clear();
        begin
            $display("  [TEST] busy_reading_clear");
            reset_dut();
            
            // Issue read request
            test_addr = 32'h0000_2000;
            issue_read(test_addr);
            
            // Verify read is active
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high before read data");
            end
            
            // Provide read data
            expected_rdata = 128'h1234_5678_9ABC_DEF0_1111_2222_3333_4444;
            provide_read_data(expected_rdata);
            
            // Check that o_valid goes low after read data valid
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read data valid");
            end
            if (o_ack !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_ack not high after read completion");
            end
            
            // Check o_rdata
            if (o_rdata !== expected_rdata) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch after read completion");
            end
        end
    endtask

    // Test 3: Verify read transaction with delayed acceptance
    task test_read_delayed_acceptance();
        begin
            $display("  [TEST] read_delayed_acceptance");
            reset_dut();
            
            // Issue read request without immediate acceptance
            @(posedge i_clk);
            #1;
            i_req = 1;
            i_write = 0;
            i_addr = 32'h0000_3000;
            i_accepted = 0;
            @(posedge i_clk);
            #1;
            // Now accept
            i_accepted = 1;
            @(posedge i_clk);
            #1;
            i_req = 0;
            i_accepted = 0;
            // Wait for DUT to process
            @(posedge i_clk);
            #1;
            @(posedge i_clk);
            #1;
            
            // Check read is active
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high after delayed acceptance");
            end
            
            // Complete read
            expected_rdata = 128'hAAAA_BBBB_CCCC_DDDD_EEEE_FFFF_0000_1111;
            provide_read_data(expected_rdata);
            
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read completion (delayed)");
            end
            if (o_rdata !== expected_rdata) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch (delayed acceptance)");
            end
        end
    endtask

    // Test 4: Verify read transaction with multiple cycles before data valid
    task test_read_multiple_cycles();
        begin
            $display("  [TEST] read_multiple_cycles");
            reset_dut();
            
            // Issue read request
            test_addr = 32'h0000_4000;
            issue_read(test_addr);
            
            // Check read is active
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high during multi-cycle read");
            end
            
            // Wait a few cycles before providing data
            repeat(3) @(posedge i_clk);
            #1;
            
            // Verify still in read state
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid dropped before data valid");
            end
            
            // Provide read data
            expected_rdata = 128'hFFFF_EEEE_DDDD_CCCC_BBBB_AAAA_9999_8888;
            provide_read_data(expected_rdata);
            
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after multi-cycle read");
            end
            if (o_rdata !== expected_rdata) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch (multi-cycle)");
            end
        end
    endtask

    // Test 5: Verify read state is not affected by write requests
    task test_read_not_affected_by_write();
        begin
            $display("  [TEST] read_not_affected_by_write");
            reset_dut();
            
            // Issue read request
            test_addr = 32'h0000_5000;
            issue_read(test_addr);
            
            // Check read is active
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high during read");
            end
            
            // Try to issue a write while reading
            @(posedge i_clk);
            #1;
            i_req = 1;
            i_write = 1;
            i_wdata = 128'h1111_2222_3333_4444_5555_6666_7777_8888;
            i_be = 16'hFFFF;
            i_addr = 32'h0000_6000;
            i_accepted = 1;
            @(posedge i_clk);
            #1;
            i_req = 0;
            i_accepted = 0;
            // Wait for DUT to process
            @(posedge i_clk);
            #1;
            @(posedge i_clk);
            #1;
            
            // Read should still be active
            if (o_valid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high after write attempt during read");
            end
            if (o_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_write not low during read after write attempt");
            end
            
            // Complete the read
            expected_rdata = 128'h0000_1111_2222_3333_4444_5555_6666_7777;
            provide_read_data(expected_rdata);
            
            if (o_valid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read completion (write interference)");
            end
            if (o_rdata !== expected_rdata) begin
                $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch (write interference)");
            end
        end
    endtask

    // Main test flow
    initial begin
        $display("Starting REQ_BUSY_READING_STATE tests");
        
        test_busy_reading_set();
        test_busy_reading_clear();
        test_read_delayed_acceptance();
        test_read_multiple_cycles();
        test_read_not_affected_by_write();
        
        $display("PASS: [REQ_BUSY_READING_STATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Test timeout");
    end

endmodule
