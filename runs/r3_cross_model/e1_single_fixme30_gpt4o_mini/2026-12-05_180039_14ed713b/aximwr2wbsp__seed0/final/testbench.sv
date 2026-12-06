module tb_aximwr2wbsp;

    // Parameters
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;

    // DUT Signals
    reg i_axi_clk;
    reg i_axi_reset_n;
    reg [C_AXI_ID_WIDTH-1:0] i_axi_awid;
    reg [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg [7:0] i_axi_awlen;
    reg [2:0] i_axi_awsize;
    reg [1:0] i_axi_awburst;
    reg [0:0] i_axi_awlock;
    reg [3:0] i_axi_awcache;
    reg [2:0] i_axi_awprot;
    reg [3:0] i_axi_awqos;
    reg i_axi_awvalid;
    reg [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
    reg i_axi_wlast;
    reg i_axi_wvalid;
    reg i_axi_bready;

    wire o_axi_awready;
    wire o_axi_wready;
    wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    wire [1:0] o_axi_bresp;
    wire o_axi_bvalid;
    wire o_wb_cyc;
    wire o_wb_stb;
    wire [AW-1:0] o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [C_AXI_DATA_WIDTH/8-1:0] o_wb_sel;
    reg i_wb_ack;
    reg i_wb_stall;
    reg i_wb_err;

    // Instantiate the DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH(C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW(AW)
    ) dut (
        .i_axi_clk(i_axi_clk),
        .i_axi_reset_n(i_axi_reset_n),
        .o_axi_awready(o_axi_awready),
        .i_axi_awid(i_axi_awid),
        .i_axi_awaddr(i_axi_awaddr),
        .i_axi_awlen(i_axi_awlen),
        .i_axi_awsize(i_axi_awsize),
        .i_axi_awburst(i_axi_awburst),
        .i_axi_awlock(i_axi_awlock),
        .i_axi_awcache(i_axi_awcache),
        .i_axi_awprot(i_axi_awprot),
        .i_axi_awqos(i_axi_awqos),
        .i_axi_awvalid(i_axi_awvalid),
        .o_axi_wready(o_axi_wready),
        .i_axi_wdata(i_axi_wdata),
        .i_axi_wstrb(i_axi_wstrb),
        .i_axi_wlast(i_axi_wlast),
        .i_axi_wvalid(i_axi_wvalid),
        .o_axi_bid(o_axi_bid),
        .o_axi_bresp(o_axi_bresp),
        .o_axi_bvalid(o_axi_bvalid),
        .i_axi_bready(i_axi_bready),
        .o_wb_cyc(o_wb_cyc),
        .o_wb_stb(o_wb_stb),
        .o_wb_addr(o_wb_addr),
        .o_wb_data(o_wb_data),
        .o_wb_sel(o_wb_sel),
        .i_wb_ack(i_wb_ack),
        .i_wb_stall(i_wb_stall),
        .i_wb_err(i_wb_err)
    );

    // Clock generation
    initial begin
        i_axi_clk = 0;
        forever #5 i_axi_clk = ~i_axi_clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_axi_reset_n = 0;
        i_axi_awvalid = 0;
        i_axi_wvalid = 0;
        i_axi_bready = 0;
        i_wb_ack = 0;
        i_wb_stall = 0;
        i_wb_err = 0;

        // Reset DUT
        #10;
        i_axi_reset_n = 1;

        // Test case 1: Simple AXI write transaction
        perform_axi_write(32'hAA, 32'h0000_0000, 4'b1111, 1);

        // Test case 2: Burst AXI write transaction
        perform_axi_write_burst(32'hBB, 32'h0000_0004, 4'b1111, 4);

        // Final check
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to perform AXI write
    task perform_axi_write(input [C_AXI_DATA_WIDTH-1:0] data, input [C_AXI_ADDR_WIDTH-1:0] addr, input [C_AXI_DATA_WIDTH/8-1:0] strb, input integer burst_len);
        begin
            // Prepare AXI write address
            i_axi_awid = 6'b000001;
            i_axi_awaddr = addr;
            i_axi_awlen = burst_len - 1;
            i_axi_awsize = 3'b010; // 4 bytes
            i_axi_awburst = 2'b00; // FIXED
            i_axi_awlock = 1'b0;
            i_axi_awcache = 4'b0000;
            i_axi_awprot = 3'b000;
            i_axi_awqos = 4'b0000;
            i_axi_awvalid = 1;

            // Wait for ready signal
            wait(o_axi_awready);
            i_axi_awvalid = 0;

            // Prepare AXI write data
            i_axi_wdata = data;
            i_axi_wstrb = strb;
            i_axi_wlast = 1;
            i_axi_wvalid = 1;

            // Wait for write ready
            wait(o_axi_wready);
            i_axi_wvalid = 0;

            // Wait for response
            wait(o_axi_bvalid);
            if (o_axi_bresp != 2'b00) begin
                $fatal(1, "FAIL: Write response error");
            end
            i_axi_bready = 1;
            #10; // Allow time for response to settle
            i_axi_bready = 0;
        end
    endtask

    // Task to perform AXI burst write
    task perform_axi_write_burst(input [C_AXI_DATA_WIDTH-1:0] data, input [C_AXI_ADDR_WIDTH-1:0] addr, input [C_AXI_DATA_WIDTH/8-1:0] strb, input integer burst_len);
        integer i;
        begin
            for (i = 0; i < burst_len; i++) begin
                // Prepare AXI write address for each burst
                i_axi_awid = 6'b000001;
                i_axi_awaddr = addr + (i * 4);
                i_axi_awlen = burst_len - 1;
                i_axi_awsize = 3'b010; // 4 bytes
                i_axi_awburst = 2'b01; // INCR
                i_axi_awlock = 1'b0;
                i_axi_awcache = 4'b0000;
                i_axi_awprot = 3'b000;
                i_axi_awqos = 4'b0000;
                i_axi_awvalid = 1;

                // Wait for ready signal
                wait(o_axi_awready);
                i_axi_awvalid = 0;

                // Prepare AXI write data
                i_axi_wdata = data + i; // Increment data for each burst
                i_axi_wstrb = strb;
                i_axi_wlast = (i == burst_len - 1);
                i_axi_wvalid = 1;

                // Wait for write ready
                wait(o_axi_wready);
                i_axi_wvalid = 0;

                // Wait for response
                wait(o_axi_bvalid);
                if (o_axi_bresp != 2'b00) begin
                    $fatal(1, "FAIL: Burst write response error at index %0d", i);
                end
                i_axi_bready = 1;
                #10; // Allow time for response to settle
                i_axi_bready = 0;
            end
        end
    endtask

endmodule
