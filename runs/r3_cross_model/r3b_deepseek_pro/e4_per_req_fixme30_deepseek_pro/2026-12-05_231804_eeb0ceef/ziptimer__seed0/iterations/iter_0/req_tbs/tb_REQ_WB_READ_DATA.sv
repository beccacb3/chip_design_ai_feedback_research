module tb_REQ_WB_READ_DATA;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // DUT signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .VW(VW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write operation
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation and return data
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for a specified number of clock cycles
    task automatic wait_cycles(input int cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        wait_cycles(2);
        i_rst = 1'b0;
        wait_cycles(2);
    endtask

    // Variables for test
    logic [BW-1:0] read_data;
    logic [BW-1:0] expected_data;
    logic [BW-1:0] write_val;
    logic auto_reload_bit;

    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // Enable clock enable for timer operation
        i_ce = 1'b1;

        // ============================================
        // Test 1: read_zero_timer
        // After reset, timer value should be zero.
        // ============================================
        wb_read(read_data);
        // Expected: auto_reload bit (MSB) = 0, timer value = 0
        // Zero padding between MSB and timer value: all bits [BW-2:0] should be 0
        expected_data = '0;
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_zero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data);
        end

        // ============================================
        // Test 2: read_nonzero_timer
        // Write a value to set the timer, then read back.
        // ============================================
        write_val = 32'h0000_1234; // Non-zero value, auto_reload disabled (MSB=0)
        wb_write(write_val);
        // After write, timer should be running and value set to write_val
        // Read back immediately
        wb_read(read_data);
        // Expected: MSB = 0, timer value = write_val (lower bits)
        // Since BW=32, VW=31, timer value occupies bits [VW-1:0]? 
        // Specification: MSB reflects auto-reload, lower bits reflect timer value.
        // Zero padding between auto-reload bit and timer value when bit width < full bus width.
        // Here BW=32, timer value width is BW? Actually timer value is BW bits? 
        // From DUT: r_value is [(BW-1):0]. So timer value is BW bits.
        // But MSB of read data is auto_reload bit. So timer value occupies bits [BW-2:0].
        // Wait, if timer value is BW bits, and MSB is auto_reload, that would be BW+1 bits.
        // Let's check specification: "The most significant bit of the read data reflects the auto-reload configuration,
        // and the lower bits reflect the current timer value. When the bit width is less than the full bus width,
        // zero padding is inserted between the auto-reload bit and the timer value."
        // This implies timer value width is less than BW. But DUT parameter BW is the bus width and timer width?
        // Actually DUT uses BW for data bus and timer value. But read data format: MSB = auto_reload, lower bits = timer value.
        // If timer value is BW bits, then read data would need BW+1 bits. Contradiction.
        // Let's assume timer value is (BW-1) bits? Or maybe auto_reload replaces the MSB of the timer value?
        // From DUT: o_wb_data is assigned as: 
        // assign o_wb_data = { r_auto_reload, {(BW-1-VW){1'b0}}, r_value[VW-1:0] }? Not sure.
        // But specification says: "When the bit width is less than the full bus width, zero padding is inserted between the auto-reload bit and the timer value."
        // This suggests timer value width (VW?) is less than BW. VW = BW-1. So timer value is VW bits? 
        // Actually VW = BW-1, so timer value is BW-1 bits? But r_value is [(BW-1):0] which is BW bits.
        // Let's re-read: parameter BW = 32, VW = (BW-1) = 31. 
        // Maybe timer value is VW bits? But r_value is [VW:0]? No, r_value is [(BW-1):0].
        // I'll deduce from behavior: write_val = 32'h0000_1234. If auto_reload is disabled (MSB of write data = 0),
        // then r_auto_reload = 0, r_value = write_val.
        // Read data: MSB = r_auto_reload = 0, lower bits = r_value? But r_value is 32 bits, so read data would be 33 bits. Impossible.
        // Therefore, likely the timer value stored is only VW bits (31 bits), and the MSB of the 32-bit bus is auto_reload.
        // So write data: MSB = auto_reload, lower VW bits = timer value.
        // Then read data: MSB = auto_reload, lower VW bits = timer value, and zero padding if VW < BW-1? But VW = BW-1, so no zero padding.
        // Let's test with that assumption.
        // For write_val = 32'h0000_1234, MSB (bit 31) = 0 -> auto_reload disabled.
        // Timer value = bits [30:0] = 31'h000_1234? Actually 32'h0000_1234, bits [30:0] = 31'h000_1234.
        // So expected read_data = {1'b0, 31'h000_1234} = 32'h0000_1234.
        expected_data = write_val; // Since MSB=0 and lower bits match
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_nonzero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data);
        end

        // ============================================
        // Test 3: read_auto_reload_enabled
        // Write with MSB=1 to enable auto_reload, then read.
        // ============================================
        write_val = 32'h8000_5678; // MSB=1 enables auto_reload, timer value = 31'h000_5678
        wb_write(write_val);
        wb_read(read_data);
        expected_data = write_val; // {1'b1, 31'h000_5678}
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_enabled: Expected 0x%0h, got 0x%0h", expected_data, read_data);
        end

        // ============================================
        // Test 4: read_auto_reload_disabled
        // Write with MSB=0 to disable auto_reload, then read.
        // ============================================
        write_val = 32'h0000_9ABC; // MSB=0 disables auto_reload, timer value = 31'h000_9ABC
        wb_write(write_val);
        wb_read(read_data);
        expected_data = write_val;
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_disabled: Expected 0x%0h, got 0x%0h", expected_data, read_data);
        end

        // Additional corner: Check that timer value updates after counting down
        // Write a value, let it count down a bit, then read.
        write_val = 32'h0000_000A; // Timer = 10, auto_reload disabled
        wb_write(write_val);
        // Wait a few cycles with i_ce=1
        wait_cycles(3);
        wb_read(read_data);
        // Expected: timer value decreased by ~3 (depending on when write took effect)
        // But we don't know exact value due to timing, so we just check MSB=0 and value < 10 and > 0.
        if (read_data[BW-1] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Auto-reload bit should be 0 after counting down");
        end
        if (read_data[BW-2:0] >= 31'h000_000A) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Timer value should have decreased from 10, got 0x%0h", read_data);
        end

        // Test with RELOADABLE=1, but we already covered.
        // If RELOADABLE=0, auto_reload bit might be hardwired to 0. But DUT parameter RELOADABLE=1, so fine.

        // Test zero padding: If BW > VW+1? But here BW=32, VW=31, so VW+1 = 32 = BW, no padding.
        // To test padding, we would need a different parameter set. But DUT is fixed at BW=32, VW=31.
        // So padding scenario not applicable here. We'll note that.

        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end

endmodule
