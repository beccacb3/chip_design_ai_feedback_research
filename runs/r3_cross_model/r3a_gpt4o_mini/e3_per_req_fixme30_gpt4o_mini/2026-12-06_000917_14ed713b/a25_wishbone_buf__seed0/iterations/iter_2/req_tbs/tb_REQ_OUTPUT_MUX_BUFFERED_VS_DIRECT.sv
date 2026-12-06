module tb_REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT;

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

        // Test output from buffer
        // Write request to buffer
        i_req = 1;
        i_write = 1;
        i_wdata = 128'hDEADBEEFDEADBEEFDEADBEEFDEADBEEF;
        i_be = 16'hFFFF;
        i_addr = 32'h00000001;
        @(posedge i_clk);
        i_accepted = 1; // Simulate acceptance
        @(posedge i_clk);
        i_accepted = 0; // Clear acceptance

        // Wait for the DUT to process the write
        @(posedge i_clk);

        // Check if buffered output is correct
        i_req = 1; // New read request
        i_write = 0; // Read operation
        i_rdata = 128'hCAFEBABECAFEBABECAFEBABECAFEBABE; // Simulated read data
        i_rdata_valid = 1; // Valid read data
        @(posedge i_clk);
        i_rdata_valid = 0; // Clear valid signal

        // Check outputs
        if (o_rdata !== 128'hCAFEBABECAFEBABECAFEBABECAFEBABE) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Output from buffer mismatch");
        end
        if (o_write !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Expected o_write to be 0 for read");
        end
        if (o_addr !== 32'h00000001) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Address mismatch");
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Expected byte enable to be all ones for read");
        end

        // Test direct write
        i_req = 1;
        i_write = 1;
        i_wdata = 128'h1234567890ABCDEF1234567890ABCDEF;
        i_be = 16'hFFFF;
        i_addr = 32'h00000002;
        @(posedge i_clk);
        i_accepted = 1; // Simulate acceptance
        @(posedge i_clk);
        i_accepted = 0; // Clear acceptance

        // Check direct write outputs
        if (o_wdata !== 128'h1234567890ABCDEF1234567890ABCDEF) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Direct write data mismatch");
        end
        if (o_write !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Expected o_write to be 1 for write");
        end
        if (o_addr !== 32'h00000002) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Address mismatch for write");
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Expected byte enable to be all ones for write");
        end

        // Test output when buffer is empty
        i_req = 1;
        i_write = 0; // Read operation
        i_addr = 32'h00000003;
        @(posedge i_clk);
        // Wait for the DUT to process the read request
        @(posedge i_clk);
        // Check outputs when buffer is empty
        if (o_rdata !== 128'h0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Expected o_rdata to be 0 when buffer is empty");
        end
        if (o_write !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Expected o_write to be 0 when buffer is empty");
        end
        if (o_addr !== 32'h00000003) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Address mismatch when buffer is empty");
        end
        if (o_be !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT] Expected byte enable to be all ones when buffer is empty");
        end

        // All tests passed
        $display("PASS: [REQ_OUTPUT_MUX_BUFFERED_VS_DIRECT]");
        $finish;
    end

endmodule
