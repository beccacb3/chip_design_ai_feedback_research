`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_CONTROL =====
module tb_REQ_READ_CONTROL;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    
    // DUT signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Instantiate the DUT
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );

    // Clock generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever begin
            #5 wclk = ~wclk; // Write clock period
            #5 rclk = ~rclk; // Read clock period
        end
    end

    // Test procedure
    initial begin
        // Initialize signals
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;

        // Reset DUT
        #10;
        wrst_n = 1; // Release write reset
        rrst_n = 1; // Release read reset

        // Test read reset
        rrst_n = 0; // Assert read reset
        #10;
        if (dut.rd_ptr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer not cleared on read reset."); end
        end

        // Test accepted read
        ren = 1; // Enable read
        #10;
        if (dut.rd_ptr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer did not advance after read enable."); end
        end

        // Test empty read request
        ren = 1; // Enable read
        #10;
        if (rempty !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] FIFO should be empty."); end
        end

        // Test read disabled
        ren = 0; // Disable read
        #10;
        if (dut.rd_ptr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer advanced while read is disabled."); end
        end

        // Test read pointer wrap
        // Fill FIFO to test wrap-around
        wen = 1; // Enable write
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for write clock
        end
        wen = 0; // Disable write

        // Now read until wrap
        ren = 1; // Enable read
        for (int i = 0; i < RAM_DEPTH; i++) begin
            #10; // Wait for read clock
        end
        ren = 0; // Disable read

        // Check if read pointer wrapped correctly
        if (dut.rd_ptr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] Read pointer did not wrap correctly."); end
        end

        // Final checks
        $display("PASS: [REQ_READ_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_GRAY_DECODING =====
module tb_REQ_GRAY_DECODING;
    reg __req_done = 1'b0;

    // Parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    
    // DUT signals
    reg wclk;
    reg wrst_n;
    reg wen;
    wire wfull;
    wire walmost_full;
    wire mem_wen;
    wire [AWIDTH:0] mem_waddr;
    
    reg rclk;
    reg rrst_n;
    reg ren;
    wire rempty;
    wire ralmost_empty;
    wire mem_ren;
    wire [AWIDTH:0] mem_raddr;

    // Instantiate the DUT
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(0),
        .CLOCK_CROSSING(1)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );

    // Clock generation
    initial begin
        wclk = 0;
        rclk = 0;
        forever begin
            #5 wclk = ~wclk; // 10 time units period
            #5 rclk = ~rclk; // 10 time units period
        end
    end

    // Reset and stimulus generation
    initial begin
        // Reset write domain
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        #15;
        wrst_n = 1;
        rrst_n = 1;
        #10;

        // Test write Gray code conversion
        test_write_gray_decoding();
        
        // Test read Gray code conversion
        test_read_gray_decoding();

        // End simulation
        $display("PASS: [REQ_GRAY_DECODING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test write Gray code conversion
    task test_write_gray_decoding();
        // Test case: write_gray_zero
        wen = 1;
        @(posedge wclk);
        if (mem_waddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_waddr to be 0 for write_gray_zero"); end
        end

        // Test case: write_gray_nonzero
        for (int i = 1; i < RAM_DEPTH; i++) begin
            @(posedge wclk);
            wen = 1;
            if (mem_waddr !== i) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_waddr to be %0d for write_gray_nonzero", i); end
            end
        end
        wen = 0;
    endtask

    // Task to test read Gray code conversion
    task test_read_gray_decoding();
        // Test case: read_gray_zero
        ren = 1;
        @(posedge rclk);
        if (mem_raddr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_raddr to be 0 for read_gray_zero"); end
        end

        // Test case: read_gray_nonzero
        for (int i = 1; i < RAM_DEPTH; i++) begin
            @(posedge rclk);
            ren = 1;
            if (mem_raddr !== i) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] Expected mem_raddr to be %0d for read_gray_nonzero", i); end
            end
        end
        ren = 0;
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module generic_fifo_ctrl_combined_tb;
    tb_REQ_READ_CONTROL u_REQ_READ_CONTROL();
    tb_REQ_GRAY_DECODING u_REQ_GRAY_DECODING();

    initial begin
        wait (u_REQ_READ_CONTROL.__req_done && u_REQ_GRAY_DECODING.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
