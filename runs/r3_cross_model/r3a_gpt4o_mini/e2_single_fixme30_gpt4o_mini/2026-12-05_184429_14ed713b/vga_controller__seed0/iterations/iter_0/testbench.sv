module tb_vga_controller;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_VISIBLE = 640;
    localparam H_FRONT_PORCH = 16;
    localparam H_SYNC_PULSE = 96;
    localparam H_BACK_PORCH = 48;
    localparam H_TOTAL = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH;
    localparam V_VISIBLE = 480;
    localparam V_FRONT_PORCH = 10;
    localparam V_SYNC_PULSE = 2;
    localparam V_BACK_PORCH = 33;
    localparam V_TOTAL = V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE + V_BACK_PORCH;

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        #5 reset_n = 1; // Release reset after 5 time units

        // Wait for some time to observe behavior
        #100000; // Wait for a sufficient number of clock cycles

        // Check outputs
        check_outputs();

        // Finish simulation
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to check outputs
    task check_outputs;
        integer hc, vc;
        reg vidon;
        reg [10:0] expected_read_addr;
        reg [3:0] expected_VGA_R, expected_VGA_G, expected_VGA_B;

        // Check reset behavior
        @(negedge reset_n);
        if (VGA_HS !== 1'b1) $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: VGA_HS should be high on reset");
        if (VGA_VS !== 1'b1) $fatal(1, "[REQ_VERTICAL_COUNTER_RESET] FAIL: VGA_VS should be high on reset");
        
        // Simulate the VGA timing
        for (vc = 0; vc < V_TOTAL; vc++) begin
            for (hc = 0; hc < H_TOTAL; hc++) begin
                // Generate the expected read address and pixel data
                if (hc < H_VISIBLE && vc < V_VISIBLE) begin
                    vidon = 1;
                    expected_read_addr = (hc / 10) + ((vc / 10) * 48);
                    expected_VGA_R = 4'd10; // Example color
                    expected_VGA_G = 4'd10;
                    expected_VGA_B = 4'd10;
                end else begin
                    vidon = 0;
                    expected_read_addr = 11'b0;
                    expected_VGA_R = 4'b0;
                    expected_VGA_G = 4'b0;
                    expected_VGA_B = 4'b0;
                end

                // Apply the current state to the DUT
                @(posedge clk_50);
                if (vidon) begin
                    if (VGA_R !== expected_VGA_R) $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: VGA_R mismatch");
                    if (VGA_G !== expected_VGA_G) $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: VGA_G mismatch");
                    if (VGA_B !== expected_VGA_B) $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: VGA_B mismatch");
                end else begin
                    if (VGA_R !== 4'b0) $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: VGA_R should be 0 during blanking");
                    if (VGA_G !== 4'b0) $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: VGA_G should be 0 during blanking");
                    if (VGA_B !== 4'b0) $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: VGA_B should be 0 during blanking");
                end

                // Check read address
                if (read_addr !== expected_read_addr) $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr mismatch");

                // Check LEDR output
                if (LEDR[8:0] !== SW[8:0]) $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR does not match SW");
                if (LEDR[9] !== reset_n) $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR[9] does not match reset_n");

                // Horizontal sync timing checks
                if (hc < H_VISIBLE) begin
                    if (VGA_HS !== 1'b0) $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS should be low during visible region");
                end else if (hc >= H_VISIBLE && hc < (H_VISIBLE + H_FRONT_PORCH)) begin
                    if (VGA_HS !== 1'b1) $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS should be high during front porch");
                end else if (hc >= (H_VISIBLE + H_FRONT_PORCH) && hc < (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE)) begin
                    if (VGA_HS !== 1'b0) $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS should be low during sync pulse");
                end else if (hc >= (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE) && hc < H_TOTAL) begin
                    if (VGA_HS !== 1'b1) $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS should be high during back porch");
                end

                // Vertical sync timing checks
                if (vc < V_VISIBLE) begin
                    if (VGA_VS !== 1'b0) $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS should be low during visible region");
                end else if (vc >= V_VISIBLE && vc < (V_VISIBLE + V_FRONT_PORCH)) begin
                    if (VGA_VS !== 1'b1) $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS should be high during front porch");
                end else if (vc >= (V_VISIBLE + V_FRONT_PORCH) && vc < (V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE)) begin
                    if (VGA_VS !== 1'b0) $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS should be low during sync pulse");
                end else if (vc >= (V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE) && vc < V_TOTAL) begin
                    if (VGA_VS !== 1'b1) $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS should be high during back porch");
                end
            end
        end
    endtask

endmodule
