module tb_a25_wishbone_buf;

    // Parameters
    localparam ADDR_WIDTH = 32;
    localparam DATA_WIDTH = 128;
    localparam BE_WIDTH = 16;

    // DUT Signals
    reg i_clk;
    reg i_req;
    reg i_write;
    reg [DATA_WIDTH-1:0] i_wdata;
    reg [BE_WIDTH-1:0] i_be;
    reg [ADDR_WIDTH-1:0] i_addr;
    reg i_accepted;
    reg [DATA_WIDTH-1:0] i_rdata;
    reg i_rdata_valid;

    wire [DATA_WIDTH-1:0] o_rdata;
    wire o_ack;
    wire o_valid;
    wire o_write;
    wire [DATA_WIDTH-1:0] o_wdata;
    wire [BE_WIDTH-1:0] o_be;
    wire [ADDR_WIDTH-1:0] o_addr;

    // Instantiate the DUT
    a25_wishbone_buf dut (
        .i_clk(i_clk),
        .i_req(i_req),
        .i_write(i_write),
        .i_wdata(i_wdata),
        .i_be(i_be),
        .i_addr(i_addr),
        .i_accepted(i_accepted),
        .i_rdata(i_rdata),
        .i_rdata_valid(i_rdata_valid),
        .o_rdata(o_rdata),
        .o_ack(o_ack),
        .o_valid(o_valid),
        .o_write(o_write),
        .o_wdata(o_wdata),
        .o_be(o_be),
        .o_addr(o_addr)
    );

    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize inputs
        i_req = 0;
        i_write = 0;
        i_wdata = 0;
        i_be = 0;
        i_addr = 0;
        i_accepted = 0;
        i_rdata = 0;
        i_rdata_valid = 0;

        // Test 1: Write request when buffer is empty
        @(posedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
        i_be = 16'hFFFF;
        i_addr = 32'h00000001;
        @(posedge i_clk);
        i_accepted = 1; // Simulate acceptance
        @(posedge i_clk);
        i_accepted = 0; // Reset acceptance

        // Check outputs
        if (!o_ack) $fatal(1, "FAIL: Write request not acknowledged.");
        if (!o_valid) $fatal(1, "FAIL: Write request not valid.");
        if (o_write !== 1) $fatal(1, "FAIL: Output write signal incorrect.");
        if (o_wdata !== i_wdata) $fatal(1, "FAIL: Output write data incorrect.");
        if (o_be !== i_be) $fatal(1, "FAIL: Output byte enable incorrect.");
        if (o_addr !== i_addr) $fatal(1, "FAIL: Output address incorrect.");

        // Test 2: Read request
        @(posedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = 32'h00000002;
        @(posedge i_clk);
        i_rdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE;
        i_rdata_valid = 1; // Simulate valid read data
        @(posedge i_clk);
        i_rdata_valid = 0; // Reset read data valid

        // Check outputs
        if (!o_ack) $fatal(1, "FAIL: Read request not acknowledged.");
        if (!o_valid) $fatal(1, "FAIL: Read request not valid.");
        if (o_rdata !== i_rdata) $fatal(1, "FAIL: Output read data incorrect.");

        // Test 3: Buffer full scenario
        @(posedge i_clk);
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1234567890ABCDEF1234567890ABCDEF;
        i_be = 16'hFFFF;
        i_addr = 32'h00000003;
        @(posedge i_clk);
        i_accepted = 1; // Simulate acceptance
        @(posedge i_clk);
        i_accepted = 0; // Reset acceptance

        // Check outputs
        if (!o_ack) $fatal(1, "FAIL: Second write request not acknowledged.");
        if (!o_valid) $fatal(1, "FAIL: Second write request not valid.");
        if (o_write !== 1) $fatal(1, "FAIL: Output write signal incorrect.");
        if (o_wdata !== i_wdata) $fatal(1, "FAIL: Output write data incorrect.");
        if (o_be !== i_be) $fatal(1, "FAIL: Output byte enable incorrect.");
        if (o_addr !== i_addr) $fatal(1, "FAIL: Output address incorrect.");

        // Test 4: Read after write
        @(posedge i_clk);
        i_req = 1;
        i_write = 0;
        i_addr = 32'h00000004;
        @(posedge i_clk);
        i_rdata = 128'hBEEFBEEFBEEFBEEFBEEFBEEFBEEFBEEF;
        i_rdata_valid = 1; // Simulate valid read data
        @(posedge i_clk);
        i_rdata_valid = 0; // Reset read data valid

        // Check outputs
        if (!o_ack) $fatal(1, "FAIL: Read request after write not acknowledged.");
        if (!o_valid) $fatal(1, "FAIL: Read request after write not valid.");
        if (o_rdata !== i_rdata) $fatal(1, "FAIL: Output read data after write incorrect.");

        // Final check
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
