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

    // Test control
    int test_count = 0;

    // Task to apply a read request
    task apply_read_request(input [31:0] addr);
        @(negedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = addr;
        i_accepted = 1;
        @(negedge i_clk);
        i_req = 0;
        i_accepted = 0;
    endtask

    // Task to provide read data
    task provide_read_data(input [127:0] data);
        @(negedge i_clk);
        i_rdata = data;
        i_rdata_valid = 1;
        @(negedge i_clk);
        i_rdata_valid = 0;
        i_rdata = 0;
    endtask

    // Task to check busy_reading_set scenario
    task check_busy_reading_set();
        $display("Checking busy_reading_set scenario...");
        
        // Apply read request
        apply_read_request(32'h0000_1000);
        
        // Check that o_valid is high and o_write is low (read request output)
        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not high after read request");
        end
        if (o_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_write not low for read request");
        end
        if (o_addr !== 32'h0000_1000) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_addr mismatch after read request");
        end
        
        // Verify the read request is accepted
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_ack not high for read request");
        end
        
        test_count++;
        $display("  busy_reading_set check passed");
    endtask

    // Task to check busy_reading_clear scenario
    task check_busy_reading_clear();
        $display("Checking busy_reading_clear scenario...");
        
        // Provide read data to complete the transaction
        provide_read_data(128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF);
        
        // Check that o_rdata is correct
        @(posedge i_clk);
        #1;
        if (o_rdata !== 128'hDEAD_BEEF_CAFE_F00D_0123_4567_89AB_CDEF) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_rdata mismatch after read data valid");
        end
        
        // Check that o_ack is high for read completion
        if (o_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_ack not high after read data valid");
        end
        
        // After read data valid, the busy_reading flag should be cleared
        // This means the module should be ready for new requests
        // Check that o_valid is low (no pending read)
        if (o_valid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] o_valid not low after read completion");
        end
        
        test_count++;
        $display("  busy_reading_clear check passed");
    endtask

    // Task to verify module is ready for new transactions
    task check_ready_for_new_transaction();
        $display("Checking module ready for new transaction...");
        
        // Apply a new read request to verify module is ready
        apply_read_request(32'h0000_2000);
        
        @(posedge i_clk);
        #1;
        if (o_valid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Module not ready for new read after busy_reading cleared");
        end
        if (o_addr !== 32'h0000_2000) begin
            $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] New read address mismatch");
        end
        
        // Complete this read
        provide_read_data(128'h0000_0000_0000_0000_0000_0000_0000_0000);
        
        test_count++;
        $display("  ready_for_new_transaction check passed");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;
        
        // Wait for reset/initialization
        repeat (3) @(posedge i_clk);
        
        // Run test scenarios
        check_busy_reading_set();
        check_busy_reading_clear();
        check_ready_for_new_transaction();
        
        // All tests passed
        $display("PASS: [REQ_BUSY_READING_STATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_BUSY_READING_STATE] Test timeout");
    end

endmodule
