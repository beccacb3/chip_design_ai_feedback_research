module tb_vga_controller;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_SYNC_PULSE = 96; // Horizontal sync pulse width
    localparam H_BACK_PORCH = 48; // Horizontal back porch
    localparam H_VISIBLE_AREA = 640; // Horizontal visible area
    localparam H_FRONT_PORCH = 16; // Horizontal front porch
    localparam H_TOTAL = H_SYNC_PULSE + H_BACK_PORCH + H_VISIBLE_AREA + H_FRONT_PORCH; // Total horizontal period

    localparam V_SYNC_PULSE = 2; // Vertical sync pulse width
    localparam V_BACK_PORCH = 33; // Vertical back porch
    localparam V_VISIBLE_AREA = 480; // Vertical visible area
    localparam V_FRONT_PORCH = 10; // Vertical front porch
    localparam V_TOTAL = V_SYNC_PULSE + V_BACK_PORCH + V_VISIBLE_AREA + V_FRONT_PORCH; // Total vertical period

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
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Apply reset
        #(CLK_PERIOD) reset_n = 1; // Release reset
        #(CLK_PERIOD * 10); // Wait for some time for DUT to stabilize

        // Check initial outputs after reset
        check_initial_conditions();

        // Test various configurations
        test_vga_signals();
        
        // Check final conditions
        check_final_conditions();

        // If all checks pass
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to check initial conditions
    task check_initial_conditions();
        if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0 || VGA_VS !== 1'b0 || VGA_HS !== 1'b0 || read_addr !== 11'b0) begin
            $fatal(1, "FAIL: Initial outputs are not zero after reset.");
        end
    endtask

    // Task to test VGA signals
    task test_vga_signals();
        integer h_count, v_count;

        // Simulate for enough time to cover a full frame
        for (v_count = 0; v_count < V_TOTAL; v_count++) begin
            for (h_count = 0; h_count < H_TOTAL; h_count++) begin
                // Wait for the clock edge
                @(posedge clk_50);
                
                // Check horizontal sync
                if (h_count < H_SYNC_PULSE && VGA_HS !== 0) begin
                    $fatal(1, "FAIL: VGA_HS should be low during sync pulse.");
                end else if (h_count >= H_SYNC_PULSE && h_count < (H_SYNC_PULSE + H_BACK_PORCH) && VGA_HS !== 1) begin
                    $fatal(1, "FAIL: VGA_HS should be high during back porch.");
                end else if (h_count >= (H_SYNC_PULSE + H_BACK_PORCH) && h_count < (H_SYNC_PULSE + H_BACK_PORCH + H_VISIBLE_AREA) && VGA_HS !== 1) begin
                    $fatal(1, "FAIL: VGA_HS should be high during visible area.");
                end else if (h_count >= (H_SYNC_PULSE + H_BACK_PORCH + H_VISIBLE_AREA) && h_count < H_TOTAL && VGA_HS !== 1) begin
                    $fatal(1, "FAIL: VGA_HS should be high during front porch.");
                end

                // Check vertical sync
                if (v_count < V_SYNC_PULSE && VGA_VS !== 0) begin
                    $fatal(1, "FAIL: VGA_VS should be low during sync pulse.");
                end else if (v_count >= V_SYNC_PULSE && v_count < (V_SYNC_PULSE + V_BACK_PORCH) && VGA_VS !== 1) begin
                    $fatal(1, "FAIL: VGA_VS should be high during back porch.");
                end else if (v_count >= (V_SYNC_PULSE + V_BACK_PORCH) && v_count < (V_SYNC_PULSE + V_BACK_PORCH + V_VISIBLE_AREA) && VGA_VS !== 1) begin
                    $fatal(1, "FAIL: VGA_VS should be high during visible area.");
                end else if (v_count >= (V_SYNC_PULSE + V_BACK_PORCH + V_VISIBLE_AREA) && v_count < V_TOTAL && VGA_VS !== 1) begin
                    $fatal(1, "FAIL: VGA_VS should be high during front porch.");
                end

                // Check pixel data output
                if (h_count >= (H_SYNC_PULSE + H_BACK_PORCH) && h_count < (H_SYNC_PULSE + H_BACK_PORCH + H_VISIBLE_AREA) &&
                    v_count >= (V_SYNC_PULSE + V_BACK_PORCH) && v_count < (V_SYNC_PULSE + V_BACK_PORCH + V_VISIBLE_AREA)) begin
                    // Inside visible area
                    if (VGA_R === 4'b0 && VGA_G === 4'b0 && VGA_B === 4'b0) begin
                        $fatal(1, "FAIL: Pixel data should not be zero in visible area.");
                    end
                end else begin
                    // Outside visible area
                    if (VGA_R !== 4'b0 || VGA_G !== 4'b0 || VGA_B !== 4'b0) begin
                        $fatal(1, "FAIL: Pixel data should be zero outside visible area.");
                    end
                end

                // Check read address
                if (read_addr !== (v_count * H_TOTAL + h_count)) begin
                    $fatal(1, "FAIL: read_addr mismatch.");
                end
            end
        end
    endtask

    // Task to check final conditions
    task check_final_conditions();
        // Final checks can be added here if needed
        // For now, we can check that the last read_addr is correct
        if (read_addr !== (V_TOTAL * H_TOTAL - 1)) begin
            $fatal(1, "FAIL: Final read_addr mismatch.");
        end
    endtask

endmodule
